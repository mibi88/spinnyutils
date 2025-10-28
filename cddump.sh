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

cdpath="/run/user/$(id -u)/gvfs/cdda:host=${cddrive#/dev/*}/"

echo "-- Dumping \`$name'..."
mkdir $name

echo "-- Copying the wav files..."
mkdir $name/wav

IFS=$'\n'

for i in $(find $cdpath -type f); do
    out=${i#$cdpath*}
    echo "-- Copying \`$i' to \`$out'..."

    mkdir -p $(dirname $name/wav/$out)

    cp $i $name/wav/$out

    if [ $? -ne 0 ]; then
        rc=$?
        unset IFS
        echo "-- Copy failed with exit code $rc!"
        exit $rc
    fi
done

unset IFS

echo "-- Making a dump with cdrdao..."

mkdir $name/cdrdao

cdrdao read-cd --device $cddrive --read-raw \
               --datafile $name/cdrdao/$name.bin $name/cdrdao/$name.toc

if [ $? -ne 0 ]; then
    rc=$?
    echo "-- Dump failed with exit code $rc!"
    exit $rc
fi

echo "-- Making a dump with readom..."

mkdir $name/readom

readom dev=$cddrive f=$name/readom/$name.bin -clone speed=1 retries=3 -v

if [ $? -ne 0 ]; then
    rc=$?
    echo "-- Dump failed with exit code $rc!"
    exit $rc
fi

echo "-- Dump succeeded!"
