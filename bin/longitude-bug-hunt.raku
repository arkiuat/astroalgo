#!/usr/bin/env raku
use lib $?FILE.IO.parent(2).absolute;   # NOT for distributed code
use Math::Angle;
use Astro::Time;
use Astro::Moon;

my %*SUB-MAIN-OPTS =
  :named-anywhere,             # allow named variables at any location
  :bundling,                   # allow bundling of named arguments
;

sub MAIN( $yy, $mm, $dd, Bool :$n = False ) {
        # the args are all going to come in as immutable IntStr, so...
        my ($y, $m, $d) = ($yy, $mm, $dd).map: *.Int;
        if $n { $y *= -1 }      #= implement a simple negative-sign flag
        my $jc = jc( $y, $m, $d );
        for (^42).map: $jc + * / 36525 {
                my $long = moon-mean-longitude($_);
                my ($lsum, $r) =  moon-lsum-dist($_);
                my $lat = moon-latitude($_);
                printf("%02d: % 3d % 3d % 3d\n",
                       $_,
                       $long.deg,
                       $lsum.deg/1e6,
                       $lat.deg,
                       ($r/1000 - 384.784)
                )
        }
}

# vi: expandtab shiftwidth=8
