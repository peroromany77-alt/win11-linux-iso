#!/usr/bin/env bash
# Run inside the folder that holds the part.* files
set -e
cat part.* > Win11-Linux-24.04-amd64.iso
echo "c7509357d73a7015c23fc4557e51f5f1a576b5bd9cd593b1fd013bb89604f243  Win11-Linux-24.04-amd64.iso" | sha256sum -c -
