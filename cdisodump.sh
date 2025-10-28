#!/bin/bash

# spinnyutils: Small scripts to dump CDs and DVDs.
# by Mibi88
#
# This software is licensed under the BSD-3-Clause license:
#
# Copyright 2025 Mibi88
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
# 1. Redistributions of source code must retain the above copyright notice,
# this list of conditions and the following disclaimer.
#
# 2. Redistributions in binary form must reproduce the above copyright notice,
# this list of conditions and the following disclaimer in the documentation
# and/or other materials provided with the distribution.
#
# 3. Neither the name of the copyright holder nor the names of its
# contributors may be used to endorse or promote products derived from this
# software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
# ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
# LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
# CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
# SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
# CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
# ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
# POSSIBILITY OF SUCH DAMAGE.

if [ $# -lt 1 ]; then
    echo "USAGE: $0 PATH [DRIVE]"
    exit 1
fi

name=$1
cddrive="/dev/sr0"

if [ -f $name ] || [ -d $name ]; then
    echo "\`$name' already exists!"
    exit 1
fi

if [ $# -gt 1 ]; then
    cddrive=$2
fi

if [ "$(lsblk -arp | grep -o $cddrive)" = "" ]; then
    echo "-- Drive \`$cddrive' not found!"
    exit 1
fi

cdpath=$(findmnt -no TARGET $cddrive)

echo "-- Dumping \`$name'..."

mkdir $name

echo "-- Creating a disk image of \`$name'..."

mkdir $name/img

dd if=$cddrive of=$name/img/$name.img status=progress

echo "-- Making an image with ddrescue"

mkdir $name/ddrescue

sectorsz=$(blockdev --getpbsz $cddrive)

ddrescue -b $sectorsz -d -r 3 -v $cddrive $name/ddrescue/${name}_forwards.iso \
         $name/ddrescue/${name}_forwards.log

if [ $? -ne 0 ]; then
    rc=$?
    unset IFS
    echo "-- Copy failed with exit code $rc!"
    exit $rc
fi

ddrescue -b $sectorsz -d -R -r 3 -v \
         $cddrive $name/ddrescue/${name}_backwards.iso \
         $name/ddrescue/${name}_backwards.log

if [ $? -ne 0 ]; then
    rc=$?
    unset IFS
    echo "-- Copy failed with exit code $rc!"
    exit $rc
fi

echo "-- Copying the files..."

dir=$name/files

mkdir $dir

IFS=$'\n'

for i in $(find $cdpath -type f); do
    out=${i#$cdpath*}

    parent=$(dirname $dir/$out)

    if [ ! -d $parent ]; then
        echo "-- Creating \`$parent'..."
    fi

    mkdir -p $parent

    if [ -f $i ]; then
        echo "-- Copying \`$i' to \`$dir/$out'..."
        cp $i $dir/$out
    fi

    if [ $? -ne 0 ]; then
        rc=$?
        unset IFS
        echo "-- Copy failed with exit code $rc!"
        exit $rc
    fi
done

unset IFS

echo "-- Dump succeeded!"
