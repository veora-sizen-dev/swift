// Editing an `@inlinable` method body inside a struct or an extension must
// recompile clients that call it. Today `parseAbstractFunctionBody` skips the
// body, so neither `S`'s fingerprint nor the extension key changes
// (rdar://195094736).
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name A -o %t/before/A.swiftmodule \
// RUN:   %t/before/S.swift %t/before/Ext.swift
// RUN: %emit-module-deps -module-name A -o %t/after/A.swiftmodule \
// RUN:   %t/after/S.swift %t/after/Ext.swift
// RUN: %compile-deps -module-name B -I %t/before \
// RUN:   -primary-file %t/client/UseMethod.swift \
// RUN:   -emit-reference-dependencies-path %t/client-UseMethod.swiftdeps
// RUN: %compile-deps -module-name B -I %t/before \
// RUN:   -primary-file %t/client/UseExt.swift \
// RUN:   -emit-reference-dependencies-path %t/client-UseExt.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/before/A.swiftmodule %t/after/A.swiftmodule \
// RUN:   --users %t/client-UseMethod.swiftdeps %t/client-UseExt.swiftdeps \
// RUN:   | %FileCheck --check-prefix=CROSS %s

// Ensure editing `@inlinable S.m()`'s body recompiles a client caller.
// CROSS: {{^}}client-UseMethod: recompile
// Ensure editing `@inlinable S.e()`'s body in an extension recompiles clients.
// CROSS: {{^}}client-UseExt: recompile

//--- before/S.swift
public struct S { @inlinable public func m() -> Int { 1 } }
//--- after/S.swift
public struct S { @inlinable public func m() -> Int { 2 } }
//--- before/Ext.swift
extension S { @inlinable public func e() -> Int { 1 } }
//--- after/Ext.swift
extension S { @inlinable public func e() -> Int { 2 } }
//--- client/UseMethod.swift
import A
func use(_ s: S) -> Int { s.m() }
//--- client/UseExt.swift
import A
func use(_ s: S) -> Int { s.e() }
