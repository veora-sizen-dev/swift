// REQUIRES: swift_swift_parser

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// `valueType:` for C++ owners: reference types use the default, value types
// (copyable, namespaced, move-only) need `valueType: true`, and the other value
// doesn't compile. Swift owners are in test/Macros/Pimpl/OwnerKinds.swift.

// RUN: %target-swift-frontend %t/right.swift -emit-sil -o /dev/null -cxx-interoperability-mode=default -target %target-swift-5.8-abi-triple -I %S/Inputs -plugin-path %swift-plugin-dir -verify
// RUN: not %target-swift-frontend -typecheck -diagnostic-style llvm -cxx-interoperability-mode=default -target %target-swift-5.8-abi-triple -I %S/Inputs -plugin-path %swift-plugin-dir %t/wrong-Shared.swift 2>&1 | %FileCheck --check-prefix=CLASS %s
// RUN: not %target-swift-frontend -typecheck -diagnostic-style llvm -cxx-interoperability-mode=default -target %target-swift-5.8-abi-triple -I %S/Inputs -plugin-path %swift-plugin-dir %t/wrong-Immortal.swift 2>&1 | %FileCheck --check-prefix=CLASS %s
// RUN: not %target-swift-frontend -typecheck -diagnostic-style llvm -cxx-interoperability-mode=default -target %target-swift-5.8-abi-triple -I %S/Inputs -plugin-path %swift-plugin-dir %t/wrong-CopyableValue.swift 2>&1 | %FileCheck --check-prefix=VALUE %s
// RUN: not %target-swift-frontend -typecheck -diagnostic-style llvm -cxx-interoperability-mode=default -target %target-swift-5.8-abi-triple -I %S/Inputs -plugin-path %swift-plugin-dir %t/wrong-NamespacedValue.swift 2>&1 | %FileCheck --check-prefix=VALUE %s
// RUN: not %target-swift-frontend -typecheck -diagnostic-style llvm -cxx-interoperability-mode=default -target %target-swift-5.8-abi-triple -I %S/Inputs -plugin-path %swift-plugin-dir %t/wrong-MoveOnly.swift 2>&1 | %FileCheck --check-prefix=VALUE %s

// CLASS: error: 'mutating' is not valid on instance methods in classes
// VALUE: error: cannot assign to property: 'self' is immutable

//--- right.swift
import PimplOwnerKinds

@Pimpl("storage", valueType: false, copyable: true)
extension Shared { var count: Int = 0 }
func use(_ o: Shared, _ other: Shared) { o.initPimpl(count: 1); o.count += 1; o.deinitPimpl(); o.initPimpl(copying: other) }
extension Shared { func selfUse() { initPimpl(); deinitPimpl() } }

@Pimpl("storage", valueType: false, copyable: true)
extension Immortal { var count: Int = 0 }
func use(_ o: Immortal, _ other: Immortal) { o.initPimpl(count: 1); o.count += 1; o.deinitPimpl(); o.initPimpl(copying: other) }
extension Immortal { func selfUse() { initPimpl(); deinitPimpl() } }

@Pimpl("storage", valueType: true, copyable: true)
extension CopyableValue { var count: Int = 0 }
func use(_ o: inout CopyableValue, _ other: borrowing CopyableValue) { o.initPimpl(count: 1); o.count += 1; o.deinitPimpl(); o.initPimpl(copying: other) }
extension CopyableValue { mutating func selfUse() { initPimpl(); deinitPimpl() } }

@Pimpl("storage", valueType: true, copyable: true)
extension ns.NamespacedValue { var count: Int = 0 }
func use(_ o: inout ns.NamespacedValue, _ other: borrowing ns.NamespacedValue) { o.initPimpl(count: 1); o.count += 1; o.deinitPimpl(); o.initPimpl(copying: other) }
extension ns.NamespacedValue { mutating func selfUse() { initPimpl(); deinitPimpl() } }

@Pimpl("storage", valueType: true, copyable: false)
extension MoveOnly { var count: Int = 0 }
func use(_ o: inout MoveOnly, _ other: borrowing MoveOnly) { o.initPimpl(count: 1); o.count += 1; o.deinitPimpl() }
extension MoveOnly { mutating func selfUse() { initPimpl(); deinitPimpl() } }
//--- wrong-Shared.swift
import PimplOwnerKinds

@Pimpl("storage", valueType: true)
extension Shared { var count: Int = 0 }

//--- wrong-Immortal.swift
import PimplOwnerKinds

@Pimpl("storage", valueType: true)
extension Immortal { var count: Int = 0 }

//--- wrong-CopyableValue.swift
import PimplOwnerKinds

@Pimpl("storage", valueType: false)
extension CopyableValue { var count: Int = 0 }

//--- wrong-NamespacedValue.swift
import PimplOwnerKinds

@Pimpl("storage", valueType: false)
extension ns.NamespacedValue { var count: Int = 0 }

//--- wrong-MoveOnly.swift
import PimplOwnerKinds

@Pimpl("storage", valueType: false)
extension MoveOnly { var count: Int = 0 }
