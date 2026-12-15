#ifndef TEST_INTEROP_CXX_PIMPL_INPUTS_PIMPL_OWNER_KINDS_H
#define TEST_INTEROP_CXX_PIMPL_INPUTS_PIMPL_OWNER_KINDS_H

#include "swift/bridging"

// C++ owners of each kind: reference types use the default `valueType:`,
// value types need `valueType: true`.

class Shared;
void retainShared(Shared *_Nonnull) noexcept;
void releaseShared(Shared *_Nonnull) noexcept;

class SWIFT_SHARED_REFERENCE(retainShared, releaseShared) Shared {
public:
  static Shared *_Nonnull create() SWIFT_RETURNS_RETAINED;
  int refs = 1;
  void *_Nullable storage = nullptr;

private:
  Shared() {}
};

class SWIFT_IMMORTAL_REFERENCE Immortal {
public:
  static Immortal *_Nonnull create();
  void *_Nullable storage = nullptr;
};

struct CopyableValue {
  CopyableValue() {}
  CopyableValue(const CopyableValue &) {}
  ~CopyableValue() {}
  void *_Nullable storage = nullptr;
};

namespace ns {
struct NamespacedValue {
  NamespacedValue() {}
  NamespacedValue(const NamespacedValue &) {}
  ~NamespacedValue() {}
  void *_Nullable storage = nullptr;
};
} // namespace ns

struct MoveOnly {
  MoveOnly() {}
  MoveOnly(const MoveOnly &) = delete;
  MoveOnly(MoveOnly &&other) noexcept : storage(other.storage) {
    other.storage = nullptr;
  }
  ~MoveOnly() {}
  void *_Nullable storage = nullptr;
};

#endif
