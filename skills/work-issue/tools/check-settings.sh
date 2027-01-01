# shellcheck shell=bash
# The settings of a run of the check. Source it. Runs on macOS's bash 3.2.

# unset_check_settings: unset each setting that would leave out tests.
unset_check_settings() { unset FACTORY_CHECK_SHARD FACTORY_CHECK_TESTS FACTORY_ONLY_TESTS; }
