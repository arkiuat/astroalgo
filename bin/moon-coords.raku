#!/usr/bin/env raku
use lib $?FILE.IO.parent(2).absolute;   # NOT for distributed code
use Math::Angle;
use Astro::Time;
use Astro::Moon;

my %*SUB-MAIN-OPTS =
  :named-anywhere,             # allow named variables at any location
  :bundling,                   # allow bundling of named arguments
;

sub MAIN( $yy, $mm, $dd, $rr?, Bool :$n = False ) {
        # the args are all going to come in as immutable IntStr, so...
        my ($y, $m, $d, $repeat) = ($yy, $mm, $dd, $rr).map: *.Int;
        $repeat //= 42;
        if $n { $y *= -1 }      #= implement a simple negative-sign flag
        my $jc = jc( $y, $m, $d );
        for ^$repeat {
                my ($long, $r, $lat)  = moon-long-dist-lat($jc + $_ / 36525);
                # distance shown as the delta from mean radius, in Mm
                printf("% 3d: % 4d % 3d % 3d\n",
                       $_,
                       $long.deg,
                       $lat.deg,
                       ($r/1000 - 384.784)
                )
        }
}

# vi: expandtab shiftwidth=8
