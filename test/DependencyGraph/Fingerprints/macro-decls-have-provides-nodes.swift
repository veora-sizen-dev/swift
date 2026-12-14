// Macro declarations (`MacroDecl`) and nested types synthesized by peer macros
// must appear as `isProvides: true` nodes in dependency graphs. Today
// `DeclFinder` omits `MacroDecl` and skips peer macros inside nominals
// (rdar://195095264).
// REQUIRES: swift_swift_parser
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t
// RUN: %host-build-swift -emit-library -no-toolchain-stdlib-rpath \
// RUN:   -o %t/%target-library-name(FpMacros) -module-name=FpMacros \
// RUN:   %t/Plugin.swift

// RUN: %emit-module-deps -module-name A \
// RUN:   -load-plugin-library %t/%target-library-name(FpMacros) \
// RUN:   -o %t/A.swiftmodule %t/Macros.swift %t/Outer.swift
// RUN: %compile-deps -module-name A \
// RUN:   -load-plugin-library %t/%target-library-name(FpMacros) \
// RUN:   -primary-file %t/Macros.swift %t/Outer.swift \
// RUN:   -emit-reference-dependencies-path %t/Macros.swiftdeps
// RUN: %swift-dependency-tool --to-yaml --input-filename=%t/A.swiftmodule \
// RUN:   > %t/module.yaml
// RUN: %swift-dependency-tool --to-yaml --input-filename=%t/Macros.swiftdeps \
// RUN:   > %t/file.yaml
// RUN: %FileCheck --check-prefix=MACRO %s < %t/module.yaml
// RUN: %FileCheck --check-prefix=MACRO %s < %t/file.yaml
// RUN: %FileCheck --check-prefix=PEER %s < %t/module.yaml

// Ensure `MacroDecl` emits a `topLevel(MyMac)` provides node in both graphs.
// MACRO:      kind:            topLevel
// MACRO-NEXT: aspect:          interface
// MACRO-NEXT: context:         ''
// MACRO-NEXT: name:            MyMac{{$}}
// MACRO-NOT:  - key:
// MACRO:      isProvides:      true

// Ensure peer-macro `Outer.Generated` emits a nominal provides node.
// PEER:       kind:            nominal
// PEER-NEXT:  aspect:          interface
// PEER-NEXT:  context:         1A5OuterV9GeneratedV{{$}}
// PEER-NEXT:  name:            ''
// PEER-NOT:   - key:
// PEER:       isProvides:      true

//--- Plugin.swift
import SwiftSyntax
import SwiftSyntaxMacros

public struct ConstMacro: ExpressionMacro {
  public static func expansion(
    of node: some FreestandingMacroExpansionSyntax,
    in context: some MacroExpansionContext
  ) -> ExprSyntax { "0" }
}
public struct GenStructMacro: PeerMacro {
  public static func expansion(
    of node: AttributeSyntax,
    providingPeersOf declaration: some DeclSyntaxProtocol,
    in context: some MacroExpansionContext
  ) throws -> [DeclSyntax] {
    ["public struct Generated { public var a = 0 }"]
  }
}
//--- Macros.swift
@freestanding(expression)
public macro MyMac() -> Int =
  #externalMacro(module: "FpMacros", type: "ConstMacro")
@attached(peer, names: named(Generated))
public macro GenStruct() =
  #externalMacro(module: "FpMacros", type: "GenStructMacro")
//--- Outer.swift
public struct Outer { @GenStruct public func anchor() {} }
