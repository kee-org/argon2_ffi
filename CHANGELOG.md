## Unreleased

* Argon2id (type 2) is now computed. Previously it returned uninitialised memory.
* The version argument is honoured (0x10 and 0x13); it was ignored before.
* Invalid type or version, and any failure, now return NULL (an exception on the Dart side) instead of garbage.

## 1.0.0

* Nullsafety "migration"

## 0.1.0

* Windows support.

## 0.0.1

* TODO: Describe initial release.
