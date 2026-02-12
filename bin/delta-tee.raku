#!/usr/bin/env raku
use lib $?FILE.IO.parent(2).absolute;   # NOT for distributed code
use Astro::Time;

# we already have NASA's polynomial approximations for ΔT
# implemented in Astro::Time. We'll implement Meeu's polynomials
# in here, and also load the table from resources (directly, not
# the way a published module would).

my %*SUB-MAIN-OPTS =
  :named-anywhere,             # allow named variables at any location
  :bundling,                   # allow bundling of named arguments
;


=begin comment
FOR NOW, just write out a table of delta-tees from the NASA polynomials,
1960 - 2026
=end comment

#sub MAIN( $yy, $mm, $dd, $rr?, Bool :$n = False ) {
#       # the args are all going to come in as immutable IntStr, so...
#       my ($y, $m, $d, $repeat) = ($yy, $mm, $dd, $rr).map: *.Int;
#       $repeat //= 42;
#       if $n { $y *= -1 }      #= implement a simple negative-sign flag
sub MAIN() {
        my (%d);
        my $f = '/Users/arkiuat/a/astroalgo/resources/sauter.work';
        my $g = '/Users/arkiuat/a/astroalgo/resources/usno.work';
        for $f.IO.lines.map:{.words} {
                my @v = @$_.map: {.Real};
                my $ym = @v[0];
                %d{$ym}<s> = @v[1];
        }
        for $g.IO.lines.map:{.words} {
                my @v = @$_.map: {.Real};
                my $ym = @v[0];
                %d{$ym}<u> = @v[1];
        }
        for %d.keys.sort.reverse {
                next unless defined %d{$_}<u> and defined %d{$_}<s>;
                printf "%6.1f   %4.3f   %4.3f    %4.3f\n",
                        $_,   %d{$_}<u>, %d{$_}<s>, %d{$_}<u> - %d{$_}<s>
        }
        # add to this:
        # Astro::Time::delta-tee($ym)
        # the result of Meeus polynomial
}

=begin comment
sub meeus-delta($ym) {
        my $t = ($ym - 2000) / 100;
        do given $ym {
                when $_ < 948 {
                        2177 + $t * (497 + $t * 44.1)
                }
                when 948 <= $_ < 1600
}
=end comment

# vi: expandtab shiftwidth=8
