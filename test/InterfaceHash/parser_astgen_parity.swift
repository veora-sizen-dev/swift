// C++ parser and `ParserASTGen` must produce identical `-dump-interface-hash`
// values for the same file, including closures with control-flow blocks inside
// top-level initializers. Today ASTGen skips `CodeBlockSyntax` in closures
// (rdar://195095019).
// REQUIRES: swift_feature_ParserASTGen
// REQUIRES: swift_swift_parser
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %target-swift-frontend -dump-interface-hash \
// RUN:   -primary-file %t/Corpus.swift 2> %t/cpp.hash
// RUN: %target-swift-frontend -dump-interface-hash \
// RUN:   -enable-experimental-feature ParserASTGen \
// RUN:   -primary-file %t/Corpus.swift 2> %t/astgen.hash
// Ensure C++ parser and ParserASTGen emit identical interface hashes.
// RUN: cmp %t/cpp.hash %t/astgen.hash

//--- Corpus.swift
public struct S { public var a = 1; public func f() -> Int { 2 } }
public let g = { if true { return 1 } else { return 2 } }()
