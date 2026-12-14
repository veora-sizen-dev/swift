// Under `-enable-library-evolution`, non-`@frozen` structs have resilient
// layout, so adding a private stored property to `Settings` must not recompile
// a downstream client using only `StoresSettings`. Guards resilient precision.
// Contrast with the `@frozen` XFAIL test in KnownIssues/UnderCompilation/
// Layout/library-evolution-frozen-layout-two-hops.swift.

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name A -enable-library-evolution \
// RUN:   -o %t/before/A.swiftmodule %t/Container.swift %t/before/Stored.swift
// RUN: %emit-module-deps -module-name A -enable-library-evolution \
// RUN:   -o %t/after/A.swiftmodule %t/Container.swift %t/after/Stored.swift
// RUN: %compile-deps -module-name B -I %t/before \
// RUN:   -primary-file %t/client/UseContainer.swift \
// RUN:   -emit-reference-dependencies-path %t/client-UseContainer.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/before/A.swiftmodule %t/after/A.swiftmodule \
// RUN:   --users %t/client-UseContainer.swiftdeps \
// RUN:   | %FileCheck --check-prefix=CROSS %s

// Ensure growing resilient `Settings` skips clients of `StoresSettings`.
// CROSS: {{^}}client-UseContainer: skip

//--- Container.swift
public struct StoresSettings { public var settings: Settings }
//--- before/Stored.swift
public struct Settings { public var a = 0 }
//--- after/Stored.swift
public struct Settings { public var a = 0; private var b = 0 }
//--- client/UseContainer.swift
import A
func use() -> Int { MemoryLayout<StoresSettings>.size }
