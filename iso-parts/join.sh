#!/bin/sh
# joins the parts into the ISO next to the repository root and checks it
cd "$(dirname "$0")" || exit 1
cat part.?? > ../Win11-Linux-26.04-amd64.iso && echo "2cbd4383864acd75f9618a861dd504f3dbeb88365349135051eb37f6ee65f643  ../Win11-Linux-26.04-amd64.iso" | sha256sum -c -
