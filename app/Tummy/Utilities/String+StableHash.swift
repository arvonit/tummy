//
//  String+StableHash.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import Foundation

nonisolated extension String {
    /// FNV-1a, because Swift's `hashValue` changes on every launch
    var stableHash: UInt64 {
        utf8.reduce(UInt64(14_695_981_039_346_656_037)) { hash, byte in
            (hash ^ UInt64(byte)) &* 1_099_511_628_211
        }
    }
}

nonisolated extension UUID {
    /// The same UUID for the same string on every launch, built from two FNV-1a hashes
    init(stableFrom string: String) {
        let high = string.stableHash
        let low = ("salt" + string).stableHash
        let bytes = withUnsafeBytes(of: (high.bigEndian, low.bigEndian)) { Array($0) }
        self.init(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }
}
