struct Packet: Equatable {
    let main: UInt8
    let sub: UInt8
    let command: UInt8
    let code: UInt16
    let data: UInt16

    fileprivate var payload: [UInt8] {
        [main, sub, command, UInt8(truncatingIfNeeded: code), UInt8(code >> 8),
         UInt8(truncatingIfNeeded: data), UInt8(data >> 8)]
    }
}

enum PacketEncoder {
    static func encode(_ packet: Packet) -> [UInt8] {
        let payload = packet.payload
        let body = [UInt8(8), 0] + payload + [bsd(payload)]
        return [0x55, 0xAA] + body + [0 &- body.reduce(0, &+)]
    }

    fileprivate static func bsd(_ payload: [UInt8]) -> UInt8 {
        payload.reduce(0) { checksum, byte in
            ((checksum >> 1) | (checksum << 7)) &+ byte
        }
    }
}

enum PacketDecoder {
    enum Failure: Error, Equatable { case framing, bsdChecksum, packetChecksum }

    static func decode(_ bytes: [UInt8]) throws -> Packet {
        guard bytes.count == 13, Array(bytes.prefix(4)) == [0x55, 0xAA, 8, 0] else {
            throw Failure.framing
        }
        guard PacketEncoder.bsd(Array(bytes[4...10])) == bytes[11] else {
            throw Failure.bsdChecksum
        }
        guard bytes[2...12].reduce(0, &+) == 0 else { throw Failure.packetChecksum }
        return Packet(main: bytes[4], sub: bytes[5], command: bytes[6],
                      code: UInt16(bytes[7]) | UInt16(bytes[8]) << 8,
                      data: UInt16(bytes[9]) | UInt16(bytes[10]) << 8)
    }
}
