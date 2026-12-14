// Module graphs built with `-enable-testing`, `-package-name`, or
// `-enable-private-imports` must keep emitting `isProvides: true` nodes for
// `internal`, `package`, and `private` decls. Guards access-level filtering.

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name A -enable-testing \
// RUN:   -o %t/testing.swiftmodule %t/Internal.swift
// RUN: %swift-dependency-tool --to-yaml \
// RUN:   --input-filename=%t/testing.swiftmodule \
// RUN:   | %FileCheck --check-prefix=PROV -DNAME=secret %s

// RUN: %emit-module-deps -module-name A -package-name MyPkg \
// RUN:   -o %t/pkg.swiftmodule %t/Pkg.swift
// RUN: %swift-dependency-tool --to-yaml \
// RUN:   --input-filename=%t/pkg.swiftmodule \
// RUN:   | %FileCheck --check-prefix=PROV -DNAME=pkgHelper %s

// RUN: %emit-module-deps -module-name A -enable-private-imports \
// RUN:   -o %t/priv.swiftmodule %t/Private.swift
// RUN: %swift-dependency-tool --to-yaml \
// RUN:   --input-filename=%t/priv.swiftmodule \
// RUN:   | %FileCheck --check-prefix=PROV -DNAME=hidden %s

// Ensure `topLevel([[NAME]])` itself is emitted as `isProvides: true`.
// PROV:      kind:            topLevel
// PROV-NEXT: aspect:          interface
// PROV-NEXT: context:         ''
// PROV-NEXT: name:            [[NAME]]{{$}}
// PROV-NOT:  - key:
// PROV:      isProvides:      true

//--- Internal.swift
func secret() -> Int { 1 }
//--- Pkg.swift
package func pkgHelper() -> Int { 1 }
//--- Private.swift
private func hidden() -> Int { 1 }
