// Editing an `@_alwaysEmitIntoClient` function's body changes the body emitted
// directly into callers even at `-Onone`, so both cross- and intra-module
// callers must recompile. Today both skip (rdar://195094736).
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

// Ensure editing `@_alwaysEmitIntoClient` body recompiles cross-module callers.
// CROSS: {{^}}client-Use: recompile
// Ensure editing `@_alwaysEmitIntoClient` body recompiles intra-module callers.
// INTRA: {{^}}Caller: recompile

//--- F-before.swift
@_alwaysEmitIntoClient public func aeic() -> Int { 1 }
//--- F-after.swift
@_alwaysEmitIntoClient public func aeic() -> Int { 2 }
//--- Caller.swift
public func call() -> Int { aeic() }
//--- client-Use.swift
import A
public func use() -> Int { aeic() }
