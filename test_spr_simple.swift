import Foundation

struct SPRFrame {
    let width: UInt16
    let height: UInt16
}

enum SPRParser {
    
    static func parse(data: Data) -> [SPRFrame] {
        let buf = [UInt8](data)
        let len = buf.count
        
        guard len >= 6, buf[0] == 0x53, buf[1] == 0x50 else { // "SP"
            print("Não é um arquivo SPR válido")
            return []
        }
        
        var off = 2
        let verMinor = buf[off]; off += 1
        let verMajor = buf[off]; off += 1
        
        let useRLE = (verMajor > 2) || (verMajor == 2 && verMinor >= 1)
        let hasPalette = (verMajor >= 1)
        
        print("Versão: \(verMajor).\(verMinor)  RLE=\(useRLE)  paleta=\(hasPalette)")
        
        let nIdx = readUInt16(buf, &off)
        var nRGBA: UInt16 = 0
        if verMajor >= 2 {
            nRGBA = readUInt16(buf, &off)
        }
        
        let total = Int(nIdx) + Int(nRGBA)
        guard total > 0 else { return [] }
        
        var frames = [SPRFrame]()
        
        // Parse indexed frames
        for i in 0..<Int(nIdx) {
            let w = readUInt16(buf, &off)
            let h = readUInt16(buf, &off)
            frames.append(SPRFrame(width: w, height: h))
            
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
            print("  Frame idx[\(i)]: \(w)x\(h)")
        }
        
        // Parse RGBA frames
        for i in 0..<Int(nRGBA) {
            let w = readUInt16(buf, &off)
            let h = readUInt16(buf, &off)
            frames.append(SPRFrame(width: w, height: h))
            
            let npx = Int(w) * Int(h)
            off += npx * 4
            
            print("  Frame rgba[\(i)]: \(w)x\(h)")
        }
        
        return frames
    }
    
    private static func readUInt16(_ buf: [UInt8], _ off: inout Int) -> UInt16 {
        let v = UInt16(buf[off]) | (UInt16(buf[off + 1]) << 8)
        off += 2
        return v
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
}

testSPRParser()
