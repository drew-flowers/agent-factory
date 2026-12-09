#!/usr/bin/env bash
# #15: Given a clone of the master repo, the same repo with main, or the develop repo, when trunk.sh runs,
# then it exits 0. Its standard output is one line: the trunk's name.
source "$(dirname "$0")/../lib/factory.sh"
( source "$(dirname "$0")/../lib/factory.sh"; fx_repo master; fx_trunk; expect_trunk master ) || exit 1
( source "$(dirname "$0")/../lib/factory.sh"; fx_repo main; fx_trunk; expect_trunk main ) || exit 1
( source "$(dirname "$0")/../lib/factory.sh"; fx_develop_repo; fx_trunk; expect_trunk develop ) || exit 1
