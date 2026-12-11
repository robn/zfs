#!/bin/ksh -p
# SPDX-License-Identifier: CDDL-1.0
#
# This file and its contents are supplied under the terms of the
# Common Development and Distribution License ("CDDL"), version 1.0.
# You may only use this file in accordance with the terms of version
# 1.0 of the CDDL.
#
# A full copy of the text of the CDDL should have accompanied this
# source.  A copy of the CDDL is also available via the Internet at
# https://opensource.org/license/CDDL-1.0.
#
# Copyright 2007 Sun Microsystems, Inc.  All rights reserved.
# Use is subject to license terms.
#

#
# Copyright (c) 2026, TrueNAS.
#

. $STF_SUITE/include/libtest.shlib


typeset testfile=$TESTDIR/testfile.$$

typeset listfile=$(mktemp)
typeset valuefile=$(mktemp)

function cleanup {
	rm -f $testfile $listfile $valuefile
	zfs set xattr=sa $TESTPOOL/$TESTFS
}

log_assert "The reserved xattr namespaces cannot be modified"
log_onexit cleanup

for x in sa dir; do
	log_must zfs set xattr=$x $TESTPOOL/$TESTFS
	log_must touch $testfile

	for ns in openzfs trusted.openzfs ; do
		# getting a nonexistent attr fails
		log_mustnot xattrutil -p $ns get $testfile absolutely_not

		# setting it fails too
		log_mustnot xattrutil -p $ns set $testfile absolutely_not=anyvalue

		# and visibily so
		log_mustnot xattrutil -p $ns get $testfile absolutely_not

		# for any virtual attributes in these namespaces, make sure
		# they can't be modified or otherwise damaged
		log_must eval "xattrutil -p $ns list $testfile > $listfile"
		cat $listfile | while read attr ; do
			# should be readable
			log_must xattrutil -p $ns get $testfile $attr

			# can't be removed
			log_mustnot xattrutil -p $ns remove $testfile $attr

			# and can't be overwritten
			log_mustnot xattrutil -p $ns set $testfile $attr=anyvalue

			# make sure its still readable and doesn't have the
			# value we tried to set. note that we can't just compare
			# it to the original value, because it's a
			# virtual/computed value, and may have changed anyway
			log_must eval "xattrutil -p $ns get $testfile $attr > $valuefile"
			typeset value=$(cat $valuefile)
			log_mustnot test "$value" = "anyvalue"
		done
	done

	log_must rm $testfile
done

log_pass "The reserved xattr namespaces cannot be modified"
