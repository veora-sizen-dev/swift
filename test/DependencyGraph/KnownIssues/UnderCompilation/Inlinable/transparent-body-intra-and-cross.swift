// Editing a `@_transparent` function's body changes SIL in both intra-module
// and cross-module callers even at `-Onone`, so both must recompile. Today
// `parseAbstractFunctionBody` skips the body (rdar://195094736).
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name A -o %t/before-module/A.swiftmodule \
// RUN:   %t/F-before.swift %t/Caller.swift
// RUN: %emit-module-deps -module-name A -o %t/after-module/A.swiftmodule \
// RUN:   %t/F-after.swift %t/Caller.swift
// RUN: %compile-deps -module-name B -I %t/before-module \
// RUN:   -primary-file %t/client-Use.swift \
// RUN:   -emit-reference-dependencies-path %t/client-Use.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/before-module/A.swiftmodule %t/after-module/A.swiftmodule \
// RUN:   --users %t/client-Use.swiftdeps \
// RUN:   | %FileCheck --check-prefix=CROSS %s

// RUN: %compile-deps -module-name A -primary-file %t/F-before.swift \
// RUN:   %t/Caller.swift \
// RUN:   -emit-reference-dependencies-path %t/F-before.swiftdeps
// RUN: %compile-deps -module-name A -primary-file %t/F-after.swift \
// RUN:   %t/Caller.swift -emit-reference-dependencies-path %t/F-after.swiftdeps
// RUN: %compile-deps -module-name A -primary-file %t/Caller.swift \
// RUN:   %t/F-before.swift \
// RUN:   -emit-reference-dependencies-path %t/Caller.swiftdeps
// RUN: %invalidated-files --edit %t/F-before.swiftdeps %t/F-after.swiftdeps \
// RUN:   --users %t/Caller.swiftdeps | %FileCheck --check-prefix=INTRA %s

// Ensure editing a `@_transparent` body recompiles cross-module callers.
// CROSS: {{^}}client-Use: recompile
// Ensure editing a `@_transparent` body recompiles intra-module callers.
// INTRA: {{^}}Caller: recompile

//--- F-before.swift
@_transparent public func tf() -> Int { 1 }
//--- F-after.swift
@_transparent public func tf() -> Int { 2 }
//--- Caller.swift
public func call() -> Int { tf() }
//--- client-Use.swift
import A
public func use() -> Int { tf() }
