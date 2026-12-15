// Editing `@available`, a generic constraint, or a conditional-conformance
// `where` clause must change the nominal node's fingerprint in both
// `.swiftmodule` and `.swiftdeps`. Today these header tokens sit outside
// `{ ... }` and leave the body fingerprint unchanged (rdar://188355949).
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name A -o %t/before.swiftmodule %t/before.swift
// RUN: %compile-deps -module-name A -primary-file %t/before.swift \
// RUN:   -emit-reference-dependencies-path %t/before.swiftdeps
// RUN: %swift-dependency-tool --to-yaml --input-filename=%t/before.swiftmodule \
// RUN:   --output-filename=%t/module-before.yaml
// RUN: %swift-dependency-tool --to-yaml --input-filename=%t/before.swiftdeps \
// RUN:   --output-filename=%t/file-before.yaml

// RUN: %emit-module-deps -module-name A -o %t/after.swiftmodule %t/after.swift
// RUN: %compile-deps -module-name A -primary-file %t/after.swift \
// RUN:   -emit-reference-dependencies-path %t/after.swiftdeps
// RUN: %swift-dependency-tool --to-yaml --input-filename=%t/after.swiftmodule \
// RUN:   --output-filename=%t/module-after.yaml
// RUN: %swift-dependency-tool --to-yaml --input-filename=%t/after.swiftdeps \
// RUN:   --output-filename=%t/file-after.yaml

// RUN: cat %t/module-after.yaml %t/module-before.yaml \
// RUN:   | %FileCheck --check-prefix=CHANGED -DT=1A1SV %s
// RUN: cat %t/file-after.yaml %t/file-before.yaml \
// RUN:   | %FileCheck --check-prefix=CHANGED -DT=1A1SV %s
// RUN: cat %t/module-after.yaml %t/module-before.yaml \
// RUN:   | %FileCheck --check-prefix=CHANGED -DT=1A3BoxV %s
// RUN: cat %t/file-after.yaml %t/file-before.yaml \
// RUN:   | %FileCheck --check-prefix=CHANGED -DT=1A3BoxV %s
// RUN: cat %t/module-after.yaml %t/module-before.yaml \
// RUN:   | %FileCheck --check-prefix=CHANGED -DT=1A4WrapV %s
// RUN: cat %t/file-after.yaml %t/file-before.yaml \
// RUN:   | %FileCheck --check-prefix=CHANGED -DT=1A4WrapV %s

// Ensure nominal `[[T]]`'s interface fingerprint changes after header edit.
// CHANGED:      kind: nominal
// CHANGED-NEXT: aspect: interface
// CHANGED-NEXT: context: [[T]]{{$}}
// CHANGED-NEXT: name: ''
// CHANGED-NEXT: fingerprint: [[FP:[0-9a-f]+]]
// CHANGED:      # Fine-grained v0
// CHANGED:      kind: nominal
// CHANGED-NEXT: aspect: interface
// CHANGED-NEXT: context: [[T]]{{$}}
// CHANGED-NEXT: name: ''
// CHANGED-NEXT: fingerprint:
// CHANGED-NOT:  [[FP]]
// CHANGED-NEXT: sequenceNumber:

//--- before.swift
public protocol P {}
public protocol Q {}
public protocol R {}
public struct S { public var x: Int = 1 }
public struct Box<T: P> { public var value: T }
public struct Wrap<T> { public var value: T }
extension Wrap: R where T: Q {}

//--- after.swift
public protocol P {}
public protocol Q {}
public protocol R {}
@available(*, deprecated)
public struct S { public var x: Int = 1 }
public struct Box<T: Q> { public var value: T }
public struct Wrap<T> { public var value: T }
extension Wrap: R where T: P {}
