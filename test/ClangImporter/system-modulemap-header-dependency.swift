// An in-project C/ObjC header in a `[system]` module map outside the SDK and
// toolchain must still appear in emitted `.d` files so edits trigger Swift
// recompilation. Today Clang drops all `[system]` headers unless
// `-track-system-dependencies` is passed.
// rdar://143120274.
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %target-swift-frontend -typecheck -I %t/normal \
// RUN:   -primary-file %t/UseNormal.swift -emit-dependencies-path %t/normal.d
// RUN: %FileCheck --check-prefix=NORMAL %s < %t/normal.d

// RUN: %target-swift-frontend -typecheck -I %t/sys \
// RUN:   -primary-file %t/UseSys.swift -emit-dependencies-path %t/sys.d
// RUN: %FileCheck --check-prefix=SYS %s < %t/sys.d

// Ensure a non-system module-map header is recorded in the `.d` file.
// NORMAL: LocalHdr.h
// Ensure an in-project `[system]` module-map header is also recorded in `.d`.
// SYS: LocalHdr.h

//--- normal/LocalHdr.h
struct LocalStruct { int x; };
//--- normal/module.modulemap
module LocalNormal { header "LocalHdr.h" export * }
//--- sys/LocalHdr.h
struct LocalSysStruct { int x; };
//--- sys/module.modulemap
module LocalSys [system] { header "LocalHdr.h" export * }
//--- UseNormal.swift
import LocalNormal
func f(_ s: LocalStruct) -> Int32 { s.x }
//--- UseSys.swift
import LocalSys
func g(_ s: LocalSysStruct) -> Int32 { s.x }
