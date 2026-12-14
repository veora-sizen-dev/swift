// C++ parser and `ParserASTGen` must emit identical fingerprints for the same
// unchanged source so switching parsers invalidates nothing. Today ASTGen
// diverges on type bodies and closure control-flow blocks (rdar://195095019).
// REQUIRES: swift_feature_ParserASTGen
// REQUIRES: swift_swift_parser
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %compile-deps -module-name A -primary-file %t/Corpus.swift \
// RUN:   %t/Use.swift -emit-reference-dependencies-path %t/Corpus-cpp.swiftdeps
// RUN: %compile-deps -module-name A \
// RUN:   -enable-experimental-feature ParserASTGen \
// RUN:   -primary-file %t/Corpus.swift %t/Use.swift \
// RUN:   -emit-reference-dependencies-path %t/Corpus-astgen.swiftdeps
// RUN: %compile-deps -module-name A -primary-file %t/Use.swift \
// RUN:   %t/Corpus.swift -emit-reference-dependencies-path %t/Use.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/Corpus-cpp.swiftdeps %t/Corpus-astgen.swiftdeps \
// RUN:   --users %t/Use.swiftdeps | %FileCheck --check-prefix=PARITY %s

// Ensure switching C++ to ASTGen on unchanged source skips `Use.swift`.
// PARITY: {{^}}Use: skip

//--- Corpus.swift
public struct S { public var a = 1; public func f() -> Int { 2 } }
public let g = { if true { return 1 } else { return 2 } }()
//--- Use.swift
func use(_ s: S) -> Int { s.a + g }
