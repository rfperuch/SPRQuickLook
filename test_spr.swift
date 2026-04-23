import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

struct SPRFrame {
    let width: UInt16
    let height: UInt16
    let rgba: Data
    
    var cgImage: CGImage? {
        let w = Int(width)
        let h = Int(height)
        guard w > 0, h > 0, rgba.count >= w * h * 4 else { return nil }
        
        guard let provider = CGDataProvider(data: rgba as CFData) else { return nil }
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        
        return CGImage(
            width: w,
            height: h,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: w * 4,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
}

enum SPRParser {
    
    static func parse(data: Data) -> [SPRFrame] {
        let buf = [UInt8](data)
        let len = buf.count
        
        guard len >= 6, buf[0] == 0x53, buf[1] == 0x50 else { // "SP"
            return []
        }
        
        var off = 2
        let verMinor = buf[off]; off += 1
        let verMajor = buf[off]; off += 1
        
        let useRLE = (verMajor > 2) || (verMajor == 2 && verMinor >= 1)
        let hasPalette = (verMajor >= 1)
        
        let nIdx = readUInt16(buf, &off)
        var nRGBA: UInt16 = 0
        if verMajor >= 2 {
            nRGBA = readUInt16(buf, &off)
        }
        
        let total = Int(nIdx) + Int(nRGBA)
        guard total > 0 else { return [] }
        
        var frames = [SPRFrame?](repeating: nil, count: total)
        var frameOffsets = [Int](repeating: 0, count: Int(nIdx))
        
        // Parse indexed frames
        for i in 0..<Int(nIdx) {
            let w = readUInt16(buf, &off)
            let h = readUInt16(buf, &off)
            frameOffsets[i] = off
            
            let npx = Int(w) * Int(h)
            if useRLE {
                var dec = 0
                while dec < npx && off < len {
                    let b = buf[off]; off += 1
                    if b != 0 {
                        dec += 1
                    } else {
                        let c = off < len ? buf[off] : 0
                        off += 1
                        dec += (c == 0) ? 1 : Int(c)
                    }
                }
            } else {
                off += npx
            }
        }
        
        // Parse RGBA frames
        for i in 0..<Int(nRGBA) {
            let idx = Int(nIdx) + i
            let w = readUInt16(buf, &off)
            let h = readUInt16(buf, &off)
            let npx = Int(w) * Int(h)
            
            var rgba = Data(count: npx * 4)
            rgba.withUnsafeMutableBytes { ptr in
                let dest = ptr.bindMemory(to: UInt8.self)
                for p in 0..<npx {
                    guard off + 3 < len else { break }
                    dest[p * 4 + 0] = buf[off + 2] // R
                    dest[p * 4 + 1] = buf[off + 1] // G
                    dest[p * 4 + 2] = buf[off + 0] // B
                    dest[p * 4 + 3] = buf[off + 3] // A
                    off += 4
                }
            }
            frames[idx] = SPRFrame(width: w, height: h, rgba: rgba)
        }
        
        // Extract palette (last 1024 bytes if present)
        var palette: [UInt8]? = nil
        if hasPalette && len >= 1024 {
            palette = Array(buf[(len - 1024)..<len])
        }
        
        // Decode indexed frames
        for i in 0..<Int(nIdx) {
            let w = readUInt16(buf, frameOffsets[i])
            let h = readUInt16(buf, frameOffsets[i] + 2)
            let npx = Int(w) * Int(h)
            var tmp = frameOffsets[i] + 4
            
            let indices: [UInt8]
            if useRLE {
                indices = rleDecode(buf, len, &tmp, npx)
            } else {
                indices = Array(buf[tmp..<(tmp + npx)])
            }
            
            let rgba: Data
            if let pal = palette {
                rgba = indexedToRGBA(indices, pal)
            } else {
                rgba = Data(count: npx * 4)
            }
            frames[i] = SPRFrame(width: w, height: h, rgba: rgba)
        }
        
        return frames.compactMap { $0 }
    }
    
    private static func readUInt16(_ buf: [UInt8], _ off: inout Int) -> UInt16 {
        let v = UInt16(buf[off]) | (UInt16(buf[off + 1]) << 8)
        off += 2
        return v
    }
    
    private static func readUInt16(_ buf: [UInt8], _ off: Int) -> UInt16 {
        return UInt16(buf[off]) | (UInt16(buf[off + 1]) << 8)
    }
    
    private static func rleDecode(_ buf: [UInt8], _ len: Int, _ off: inout Int, _ total: Int) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: total)
        var i = 0
        while i < total && off < len {
            let b = buf[off]; off += 1
            if b != 0 {
                out[i] = b
                i += 1
            } else {
                let c = off < len ? buf[off] : 0
                off += 1
                if c == 0 {
                    out[i] = 0
                    i += 1
                } else {
                    i += Int(c)
                }
            }
        }
        return out
    }
    
    private static func indexedToRGBA(_ indices: [UInt8], _ palette: [UInt8]) -> Data {
        let npx = indices.count
        var rgba = Data(count: npx * 4)
        rgba.withUnsafeMutableBytes { ptr in
            let dest = ptr.bindMemory(to: UInt8.self)
            for i in 0..<npx {
                let p = Int(indices[i])
                dest[i * 4 + 0] = palette[p * 4 + 0] // R
                dest[i * 4 + 1] = palette[p * 4 + 1] // G
                dest[i * 4 + 2] = palette[p * 4 + 2] // B
                dest[i * 4 + 3] = (p == 0) ? 0 : 255  // A
            }
        }
        return rgba
    }
}

// Teste do parser SPR
func testSPRParser() {
    let testFile = "/Users/digos/spr-quick-previewer/test.spr"
    
    guard let data = FileManager.default.contents(atPath: testFile) else {
        print("Erro: Não foi possível ler o arquivo \(testFile)")
        return
    }
    
    print("Arquivo: \(testFile) (\(data.count) bytes)")
    
    let frames = SPRParser.parse(data: data)
    
    if frames.isEmpty {
        print("Nenhum frame encontrado")
        return
    }
    
    print("Frames encontrados: \(frames.count)")
    
    for (i, frame) in frames.enumerated() {
        print("  Frame \(i): \(frame.width)x\(frame.height)")
    }
    
    // Salvar o primeiro frame como PNG
    if let frame = frames.first(where: { $0.width > 0 && $0.height > 0 }),
       let cgImage = frame.cgImage {
        
        let outputPath = "/tmp/spr_test_output.png"
        let url = URL(fileURLWithPath: outputPath) as CFURL
        
        guard let destination = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil) else {
            print("Erro: Não foi possível criar o destino da imagem")
            return
        }
        
        CGImageDestinationAddImage(destination, cgImage, nil)
        
        if CGImageDestinationFinalize(destination) {
            print("PNG salvo em \(outputPath)")
        } else {
            print("Erro: Não foi possível salvar o PNG")
        }
    }
}

testSPRParser()
