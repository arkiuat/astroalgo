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
the polynomials have the lowest error for the most recent dates
i.e. they're best in exactly the places where you don't need them
=end comment

#sub MAIN( $yy, $mm, $dd, $rr?, Bool :$n = False ) {
#       # the args are all going to come in as immutable IntStr, so...
#       my ($y, $m, $d, $repeat) = ($yy, $mm, $dd, $rr).map: *.Int;
#       $repeat //= 42;
#       if $n { $y *= -1 }      #= implement a simple negative-sign flag
sub MAIN() {
        my $f = '/Users/arkiuat/a/astroalgo/resources/usno0';
        # format:       fracyear    deltat
        for ($f ~ 0).IO.lines.map:{.words} {
                printf "%7.2f    % 3s\n", |@$_.map: {.Real}
        }
        # format:       year    month   deltat
        for ($f ~ 1).IO.lines.map:{.words} {
                my @v = @$_.map: {.Real};
                my $ym = @v[0] + (@v[1] - 1) / 12;
                printf "%7.2f    % 3s\n", $ym.round(0.01), @v[2]
        }
        # format:       fracyear     deltat       data-to-discard
        for ($f ~ 2).IO.lines.map:{.words} {
                printf "%7.2f    % 3s\n", |@$_[0..1].map: {.Real}
        }
}

sub generate-polynom-deltas() {
        for 1660, 1670, 1680 ... 1800 {
                printf "%6.1f   %4.3f\n", $_, delta-tee($_)
        }
        for 1801..1950 {
                printf "%6.1f   %4.3f\n", $_, delta-tee($_)
        }
        for 1950.5, 1951, 1951.5 ... 1984.5 {
                printf "%6.1f   %4.3f\n", $_, delta-tee($_)
        }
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

sub collate-sources() {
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
}

sub some-random-collation() {
        say 'Year     usno sauter avg   polynom poly-err';
        my $f = '/Users/arkiuat/a/astroalgo/resources/sauter-usno-collate';
        for $f.IO.lines.map:{.words} {
                my @v = @$_.map: {.Real};
                with delta-tee(@v[0]) {
                     my $avg = ((@v[1] + @v[2]) / 2).round(1);
                     printf "%6.1f   % 3s  % 3s   % 3s     % 3s  %5.1f%%\n",
                        @v[0],   @v[1].round(1), @v[2].round(1),
                        $avg.round(1), $_.round(1), 100*($_ - $avg)/$avg
                }
        }
        # add to this:
        # the result of Meeus polynomial meeus-delta($ym)
}


# vi: expandtab shiftwidth=8
