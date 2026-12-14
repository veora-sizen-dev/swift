// A caller that reads an opaque result (`some P`) reaches the underlying type
// through the opaque type's runtime descriptor rather than naming it in IR, so
// it need not recompile when the underlying type changes.
// Contrast with
// KnownIssues/UnderCompilation/Semantic/opaque-result-forwarding.swift.

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %target-swift-frontend -emit-ir -Onone -module-name A \
// RUN:   -parse-as-library -primary-file %t/Third.swift \
// RUN:   %t/Outer.swift %t/Ext.swift \
// RUN:   | %FileCheck --check-prefix=IR --implicit-check-not=Impl1 %s
// RUN: %target-swift-frontend -emit-ir -O -module-name A \
// RUN:   -parse-as-library -primary-file %t/Third.swift \
// RUN:   %t/Outer.swift %t/Ext.swift \
// RUN:   | %FileCheck --check-prefix=IR --implicit-check-not=Impl1 %s

// Ensure IR references only `rendered`'s opaque descriptor, not `Impl1`.
// IR: 8renderedQrvpQO

//--- Outer.swift
public protocol P {}
public struct Impl1: P {}
public struct Outer {}
//--- Ext.swift
extension Outer { public var rendered: some P { Impl1() } }
//--- Third.swift
func third() -> Int { MemoryLayout.size(ofValue: Outer().rendered) }
