// Top-level variables and precedencegroups must each have their own
// fingerprint in both graphs: an adjacent decl must keep it, while editing the
// variable's type or precedencegroup's associativity must change it. Today
// neither has a fingerprint and both rely on `Node 0` (rdar://188355949).
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name A -o %t/before.swiftmodule \
// RUN:   %t/before.swift
// RUN: %compile-deps -module-name A -primary-file %t/before.swift \
// RUN:   -emit-reference-dependencies-path %t/before.swiftdeps
// RUN: %swift-dependency-tool --to-yaml \
// RUN:   --input-filename=%t/before.swiftmodule > %t/module-before.yaml
// RUN: %swift-dependency-tool --to-yaml \
// RUN:   --input-filename=%t/before.swiftdeps > %t/file-before.yaml

// RUN: %emit-module-deps -module-name A -o %t/sibling.swiftmodule \
// RUN:   %t/sibling.swift
// RUN: %compile-deps -module-name A -primary-file %t/sibling.swift \
// RUN:   -emit-reference-dependencies-path %t/sibling.swiftdeps
// RUN: %swift-dependency-tool --to-yaml \
// RUN:   --input-filename=%t/sibling.swiftmodule > %t/module-sibling.yaml
// RUN: %swift-dependency-tool --to-yaml \
// RUN:   --input-filename=%t/sibling.swiftdeps > %t/file-sibling.yaml

// RUN: %emit-module-deps -module-name A -o %t/edited.swiftmodule \
// RUN:   %t/edited.swift
// RUN: %compile-deps -module-name A -primary-file %t/edited.swift \
// RUN:   -emit-reference-dependencies-path %t/edited.swiftdeps
// RUN: %swift-dependency-tool --to-yaml \
// RUN:   --input-filename=%t/edited.swiftmodule > %t/module-edited.yaml
// RUN: %swift-dependency-tool --to-yaml \
// RUN:   --input-filename=%t/edited.swiftdeps > %t/file-edited.yaml

// RUN: cat %t/module-before.yaml %t/module-sibling.yaml \
// RUN:   | %FileCheck --check-prefix=SAME -DNAME=gv %s
// RUN: cat %t/file-before.yaml %t/file-sibling.yaml \
// RUN:   | %FileCheck --check-prefix=SAME -DNAME=gv %s
// RUN: cat %t/module-before.yaml %t/module-sibling.yaml \
// RUN:   | %FileCheck --check-prefix=SAME -DNAME=CustomPrec %s
// RUN: cat %t/file-before.yaml %t/file-sibling.yaml \
// RUN:   | %FileCheck --check-prefix=SAME -DNAME=CustomPrec %s

// RUN: cat %t/module-edited.yaml %t/module-before.yaml \
// RUN:   | %FileCheck --check-prefix=CHANGED -DNAME=gv %s
// RUN: cat %t/file-edited.yaml %t/file-before.yaml \
// RUN:   | %FileCheck --check-prefix=CHANGED -DNAME=gv %s
// RUN: cat %t/module-edited.yaml %t/module-before.yaml \
// RUN:   | %FileCheck --check-prefix=CHANGED -DNAME=CustomPrec %s
// RUN: cat %t/file-edited.yaml %t/file-before.yaml \
// RUN:   | %FileCheck --check-prefix=CHANGED -DNAME=CustomPrec %s

// Ensure adding a sibling decl preserves `[[NAME]]`'s own fingerprint.
// SAME:      name:            [[NAME]]{{$}}
// SAME-NEXT: fingerprint:     [[FP:[0-9a-f]+]]
// SAME:      # Fine-grained v0
// SAME:      name:            [[NAME]]{{$}}
// SAME-NEXT: fingerprint:     [[FP]]{{$}}

// Ensure editing `[[NAME]]` changes its own fingerprint.
// CHANGED:      name:            [[NAME]]{{$}}
// CHANGED-NEXT: fingerprint:     [[FP:[0-9a-f]+]]
// CHANGED:      # Fine-grained v0
// CHANGED:      name:            [[NAME]]{{$}}
// CHANGED-NOT:  [[FP]]
// CHANGED:      sequenceNumber:

//--- before.swift
public var gv: Int = 0
precedencegroup CustomPrec { associativity: left }
//--- sibling.swift
public var gv: Int = 0
precedencegroup CustomPrec { associativity: left }
private func probe() {}
//--- edited.swift
public var gv: Int8 = 0
precedencegroup CustomPrec { associativity: right }
