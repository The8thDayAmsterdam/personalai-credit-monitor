#!/bin/zsh
set -euo pipefail
out=build/CreditMonitor.iconset
mkdir -p "$out"
for n in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""
    if [[ $scale == 2 ]]; then suffix="@2x"; fi
    sips -z $((n*scale)) $((n*scale)) Assets/CreditMonitor.png --out "$out/icon_${n}x${n}${suffix}.png" >/dev/null
  done
done
/usr/bin/perl -e '
my $body="";
for my $pair (qw(icp4:16 ic11:16@2x icp5:32 ic12:32@2x ic07:128 ic13:128@2x ic08:256 ic14:256@2x ic09:512 ic10:512@2x)) {
 my ($type,$n,$scale)=$pair =~ /^(.{4}):(\d+)(.*)$/;
 open my $fh,"<:raw","build/CreditMonitor.iconset/icon_${n}x${n}${scale}.png" or die $!;
 local $/;my $data=<$fh>;
 $body.=pack("a4N",$type,8+length($data)).$data;
}
print pack("a4N","icns",8+length($body)).$body;
' > build/CreditMonitor.icns
