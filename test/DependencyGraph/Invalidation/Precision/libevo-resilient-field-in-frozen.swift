// Under `-enable-library-evolution`, `@frozen Container` stores a resilient
// (non-`@frozen`) `Settings`. Adding a private field to `Settings` does not
// change `client-Use`'s SIL (layout is computed dynamically via VWT), so
// `client-Use` safely skips. Guards resilient layout precision.

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -enable-library-evolution -module-name A \
// RUN:   -o %t/before-module/A.swiftmodule %t/Settings-before.swift \
// RUN:   %t/Container.swift
// RUN: %emit-module-deps -enable-library-evolution -module-name A \
// RUN:   -o %t/after-module/A.swiftmodule %t/Settings-after.swift \
// RUN:   %t/Container.swift
// RUN: %compile-deps -module-name B -I %t/before-module \
// RUN:   -primary-file %t/client-Use.swift \
// RUN:   -emit-reference-dependencies-path %t/client-Use.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/before-module/A.swiftmodule %t/after-module/A.swiftmodule \
// RUN:   --users %t/client-Use.swiftdeps \
// RUN:   | %FileCheck --check-prefix=CROSS %s

// Ensure growing resilient `Settings` inside `@frozen Container` skips clients.
// CROSS: {{^}}client-Use: skip

//--- Settings-before.swift
public struct Settings { public var a: Int = 1; public init() {} }
//--- Settings-after.swift
public struct Settings {
  public var a: Int = 1
  private var b: Int = 2
  public init() {}
}
//--- Container.swift
@frozen public struct Container { public var s = Settings(); public init() {} }
//--- client-Use.swift
import A
public func use() -> Int { MemoryLayout<Container>.size }
