// Reordering source files passed to `-emit-module` must produce identical
// fingerprints for types with multiple extensions, the module node, and
// overloaded top-level functions. Guards against order-dependent hashing.

// RUN: %empty-directory(%t)
// RUN: split-file %s %t
// RUN: %empty-directory(%t/order1)
// RUN: %empty-directory(%t/order2)

// RUN: %emit-module-deps -module-name A -o %t/order1/A.swiftmodule \
// RUN:   %t/F1.swift %t/F2.swift
// RUN: %emit-module-deps -module-name A -o %t/order2/A.swiftmodule \
// RUN:   %t/F2.swift %t/F1.swift
// RUN: %swift-dependency-tool --to-jsonl \
// RUN:   --input-filename=%t/order1/A.swiftmodule \
// RUN:   --input-filename=%t/order2/A.swiftmodule > %t/orders.json

// RUN: %FileCheck --check-prefix=HEX -DK=sourceFileProvide \
// RUN:   -DR='"context":"","name":"A"' %s < %t/orders.json
// RUN: %FileCheck --check-prefix=HEX \
// RUN:   -DK=nominal -DR='"context":"1A2S1V","name":""' %s < %t/orders.json
// RUN: %FileCheck --check-prefix=OV \
// RUN:   -DK=topLevel -DR='"context":"","name":"ov"' %s < %t/orders.json

// Ensure `[[K]]`'s non-null fingerprint matches across order1 (line 1) and
// order2 (line 2).
// HEX: "[[K]]","aspect":"interface",[[R]]},"fingerprint":"[[FP:[0-9a-f]+]]"
// HEX-NEXT: "[[K]]","aspect":"interface",[[R]]},"fingerprint":"[[FP]]"

// Ensure `topLevel(ov)`'s fingerprint (absent today, hex once fingerprinted)
// matches across order1 (line 1) and order2 (line 2).
// OV: "[[K]]","aspect":"interface",[[R]]}[[FP:[^}]*]]"sequenceNumber":
// OV-NEXT: "[[K]]","aspect":"interface",[[R]]}[[FP]]"sequenceNumber":

//--- F1.swift
public struct S1 {}
public func ov(_ x: Int) -> Int { x }
extension S1 { public func e1() -> Int { 1 } }
//--- F2.swift
public struct S2 {}
public func ov(_ x: String) -> String { x }
extension S1 { public func e2() -> Int { 2 } }
