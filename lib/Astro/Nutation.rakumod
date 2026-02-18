unit module Astro::Nutation:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;
# Ch 22,  Nutation and the Obliquity of the Earth (Meeus 1998)
# functions for computing Earth's mean obliquity,
#                         nutation in obliquity, and
#                         nutation in (celestial) longitude

# Time is in TD Julian-centuries from epoch J2000.0 (2451545.0) throughout!
# namely (JDE - J2000) / 36525
# JDE being Julian days in TT (UT1 + Δ T)
# When a formula calls for Julian-millennia (or even myriads), we use $jc as the
# arg and make the adjustment internally.

# this is the full-precision version
sub earth-true-obliquity( $jc --> Math::Angle ) is export {
#       earth-mean-obliquity($jc) + nutation-in-obliquity($jc)       # NYI
        earth-mean-obliquity($jc) + nutation-in-obliquity-linear($jc)
}

# earth-true-obliquity-cubic is less precise: use only when resource-limited
sub earth-true-obliquity-cubic( $jc --> Math::Angle ) is export {
        earth-mean-obliquity-cubic($jc) + nutation-in-obliquity-linear($jc)
}

=begin comment
The tricky part with the next two subs is that the constant term (which we have
already in Math::Angle form as MEAN-OBLIQUITY-BASIS) is in given in degrees
(DMS), but the remaining coefficients are given in arcseconds/JC.
This is why we don't use horner-polynomial() here.

Can you refactor this better if you just convert the constant to arcseconds?
=end comment

constant MEAN-OBLIQUITY-BASIS = Math::Angle.new( :23deg, :26min, :sec(21.448) );

#| Lasker's mean-obliquity formula (22.3 in Meeus) is a polynomial of degree 10
sub earth-mean-obliquity( $jc, :$force = False
--> Math::Angle ) is export {
        if $jc.abs > 100 {           #= inaccuracy > 2 arcsec
                fail 'earth-mean-obliquity will be meaningless' unless $force;
                warn 'earth-mean-obliquity will be inaccurate'
        }
        my $jmyr = $jc / 100;  #= arg to Lasker's is myriannums, not centuries
        my @coeff = [  -4890.93,
                          -1.55,
                        1999.25,
                         -51.38,
                        -249.67,
                         -39.05,
                           7.12,
                          27.87,
                           5.79,
                           2.45 ];
        my $arcsec = 0;
        for @coeff.reverse {
                $arcsec += $_;
                $arcsec *= $jmyr;
        }
        MEAN-OBLIQUITY-BASIS + Math::Angle.new(:sec( $arcsec ))
        # Compare the above to code from Math::Horner::horner-polynomial:
        # unlike there (below), here (above) the constant term is separated
        # out and added back in at the end. That's why the addition and
        # multiplication happen in different orders within the two loops.
        #
        #       my $accum = @coeff.pop;
        #       for @coeff.reverse {
        #               $accum *= $x;
        #               $accum += $_;
        #       }
        #       $accum
        #
        # Again, we do this because Meeus gives the constant term in DMS
        # and all the other coefficients in arcseconds. We may see this
        # situation again and may want to generalize this "exceptional"
        # approach.

}

# earth-mean-obliquity-cubic offers less precision: use if resource-limited
sub earth-mean-obliquity-cubic( $jc, :$force = False
--> Math::Angle ) is export {
        if $jc.abs > 40 {               # inaccuracy > 10 arcsec
                fail 'use earth-mean-obliquity instead'unless $force;
                warn 'earth-mean-obliquity-cubic will be very imprecise'
        }
        elsif $jc.abs > 20 {            # inaccuracy > 1 arcsec
                warn 'earth-mean-obliquity-cubic too imprecise'unless $force;
        }
        MEAN-OBLIQUITY-BASIS + Math::Angle.new(:sec(
                $jc * ( -46.8150 + $jc * ( 0.00059 + $jc * 0.001813 ) )
        ))
}

###### NUTATION ################################################################

# When full accuracy is not needed (nearest arcsecond suffices), use
#       nutation-in-longitude-linear($jc)               for Δ ψ  and
#       nutation-in-obliquity-linear($jc)               for Δ ε

# The following four functions are used both in
# 1. the imprecise method (immediately following) and
# 2. the precise (1980 IAU theory) method (further below, NYI).
# The parameter is TD in Julian centuries from the epoch J2000.0;
# all four are defined on p 144, ch 22, Meeus 1998, as is Ω (node longitude)

# Where similarities obtain between the functions here and
# similarly named ones in Astro::Moon, the content of the
# Astro::Moon one (which is usually more detailed) is copied in
# a comment below for comparison.


#| D : similar to the cubic terms of Astro::Moon::moon-sun-mean-elongation,
#|                                   which is quartic
sub moon-sun-mean-elongation( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hcubic(
                $jc, 297.85036,   445267.111480,  -0.0019142, 1/189474
        ) ) )
# norm-deg(hquartic(
#               $jc, 297.8501921, 445267.1114034, -0.0018819, 1/545868,
# -1/113065000))
}

#| M : similar to Astro::Moon::sun-mean-anomaly
sub sun-mean-anomaly( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hcubic(
                $jc, 357.52772,   35999.050340,  -0.0001603, 1/300000
        ) ) )
# norm-deg(hcubic(
#               $jc, 357.5291092, 35999.0502909, -0.0001536, 1/24490000) )
}

#| M′ : moon mean anomaly (mean angle between Moon and perigee)
#| similar to cubic terms of Astro::Moon::moon-mean-anomaly, which is quartic
sub moon-mean-anomaly( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hcubic(
                $jc, 134.96298,   477198.867398,  0.0086972, 1/56250
        ) ) )
# norm-deg(hquartic(
#               $jc, 134.9633694, 477198.8675055, 0.0087414, 1/69699,
# -1/14712000))
}

#| F : arg of lat (mean angle between Moon and node)
#| similar to cubic terms of Astro::Moon::moon-argument-of-latitude,
#|                               which is quartic
sub moon-argument-of-latitude( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hcubic(
                $jc, 93.27191,   483202.017538,  -0.0036825,  1/327270
        ) ) )
# norm-deg(hquartic(
#               $jc, 93.2720950, 483202.0175233, -0.0036539, -1/3256000,
# 1/863310000))
}

################################################################################
#
## imprecise nutation, which gives the following accuracy:
#    nutation in longitude (Δ ψ ): 0.5 arcminutes ( 2 microrad, 400 nanoturns)
#    nutation in obliquity (Δ ε ): 0.1 arcminutes ( 500 nanorad, 80 nanoturns)

#| Specifically, this is the longitude of the ascending node of the Moon's
#| mean orbit on the ecliptic, measured from the mean equinox of date.
#| Ω    (less precise)
sub node-longitude-linear( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hlinear( $jc, 125.04452, -1934.136261) ) )
}

#| L
sub sun-mean-longitude( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hlinear( $jc, 280.4665,  36000.7698 ) ) )
} #= note this is different from Astro::Sun::mean-longitude


#| L′ : the linear terms of Astro::Moon::moon-mean-longitude, which is quartic
sub moon-mean-longitude( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hlinear( $jc, 218.3165,    481267.8813 ) ) )
#                    norm-deg(hquartic( $jc, 218.3164477, 481267.88123421,
#                                       -0.0015786, 1/538841, 1/65194000))
}

#| Δψ
sub nutation-in-longitude-linear( $jc --> Math::Angle ) is export {
        Math::Angle.new( :sec(
                  -17.20 * node-longitude-linear($jc).sin
                -   1.32 * (2 * sun-mean-longitude($jc)).sin
                -   0.23 * (2 * moon-mean-longitude($jc)).sin
                +   0.21 * (2 * node-longitude-linear($jc)).sin
        ) )
}

#| Δε
sub nutation-in-obliquity-linear( $jc --> Math::Angle ) is export {
        Math::Angle.new( :sec(
                    9.20 * node-longitude-linear($jc).cos
                +   0.57 * (2 * sun-mean-longitude($jc)).cos
                +   0.10 * (2 * moon-mean-longitude($jc)).cos
                +   0.09 * (2 * node-longitude-linear($jc)).cos
        ) )
}

###########################################################################
### NOT YET IMPLEMENTED
### precise nutation according to the 1980 IAU Theory of Nutation
#
# We can go ahead and implement this: I believe it will be very similar
# to what I've already done in Astro::Moon


#| Ω  (more precise) use (instead of node-longitude-linear) for the following
sub node-longitude( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hcubic(
                $jc, 125.04452,   -1934.136261, 0.0020708, 1/450000
        ) ) )
}

# the long list of constants for these (@coefficients_nut1980) is taken from
# https://astrogreg.com/snippets/nutation1980/nutation1980.html

=begin comment
Here the coefficients are presented in the same order as in the
"Explanatory Supplement to the Astronomical Almanac 1992", which
is the same order used in NASA's SPICE library, and IAU's SOFA.

There are nine coefficients in each row, and these are (by index):
0 - 4 multipliers for D, M, M', F, and Ω  respectively
5 - 6 coefficients of the sine of the argument (Δ ψ )
7 - 8 coefficients of the cosine of the argument (Δ ε )

D is moon-sun-mean-elongation,
M is sun-mean-anomaly,
M′is moon-mean-anomaly,
F is moon-argument-of-latitude, and
Ω  is longitude of the ascending node of the Moon's mean orbit on
      the ecliptic, measured from the mean equinox of date.

To compute with these, they should be sorted from least significant to
most significant, then accumulated in that order to prevent floating
point rounding. (Although even better, in Raku we should instead make
sure that only rational arithmetic is used and not floating-point.)
=end comment

#| Table 3.222.1  (Table 22.A on pp 144-5 of Meeus 1998 is an abridgement of this)
#| These should be spaced out evenly with signs and radix points aligned,
#| but do that with code, not by hand.
my constant @coefficients_nut1980 = [
    [0, 0, 0, 0, 1, -171996.0, -174.2, 92025.0, 8.9],
    [0, 0, 0, 0, 2, 2062.0, 0.2, -895.0, 0.5],
    [-2, 0, 2, 0, 1, 46.0, 0.0, -24.0, 0.0],
    [2, 0, -2, 0, 0, 11.0, 0.0, 0.0, 0.0],
    [-2, 0, 2, 0, 2, -3.0, 0.0, 1.0, 0.0],
    [1, -1, 0, -1, 0, -3.0, 0.0, 0.0, 0.0],
    [0, -2, 2, -2, 1, -2.0, 0.0, 1.0, 0.0],
    [2, 0, -2, 0, 1, 1.0, 0.0, 0.0, 0.0],
    [0, 0, 2, -2, 2, -13187.0, -1.6, 5736.0, -3.1],
    [0, 1, 0, 0, 0, 1426.0, -3.4, 54.0, -0.1],
    [0, 1, 2, -2, 2, -517.0, 1.2, 224.0, -0.6],
    [0, -1, 2, -2, 2, 217.0, -0.5, -95.0, 0.3],
    [0, 0, 2, -2, 1, 129.0, 0.1, -70.0, 0.0],
    [2, 0, 0, -2, 0, 48.0, 0.0, 1.0, 0.0],
    [0, 0, 2, -2, 0, -22.0, 0.0, 0.0, 0.0],
    [0, 2, 0, 0, 0, 17.0, -0.1, 0.0, 0.0],
    [0, 1, 0, 0, 1, -15.0, 0.0, 9.0, 0.0],
    [0, 2, 2, -2, 2, -16.0, 0.1, 7.0, 0.0],
    [0, -1, 0, 0, 1, -12.0, 0.0, 6.0, 0.0],
    [-2, 0, 0, 2, 1, -6.0, 0.0, 3.0, 0.0],
    [0, -1, 2, -2, 1, -5.0, 0.0, 3.0, 0.0],
    [2, 0, 0, -2, 1, 4.0, 0.0, -2.0, 0.0],
    [0, 1, 2, -2, 1, 4.0, 0.0, -2.0, 0.0],
    [1, 0, 0, -1, 0, -4.0, 0.0, 0.0, 0.0],
    [2, 1, 0, -2, 0, 1.0, 0.0, 0.0, 0.0],
    [0, 0, -2, 2, 1, 1.0, 0.0, 0.0, 0.0],
    [0, 1, -2, 2, 0, -1.0, 0.0, 0.0, 0.0],
    [0, 1, 0, 0, 2, 1.0, 0.0, 0.0, 0.0],
    [-1, 0, 0, 1, 1, 1.0, 0.0, 0.0, 0.0],
    [0, 1, 2, -2, 0, -1.0, 0.0, 0.0, 0.0],
    [0, 0, 2, 0, 2, -2274.0, -0.2, 977.0, -0.5],
    [1, 0, 0, 0, 0, 712.0, 0.1, -7.0, 0.0],
    [0, 0, 2, 0, 1, -386.0, -0.4, 200.0, 0.0],
    [1, 0, 2, 0, 2, -301.0, 0.0, 129.0, -0.1],
    [1, 0, 0, -2, 0, -158.0, 0.0, -1.0, 0.0],
    [-1, 0, 2, 0, 2, 123.0, 0.0, -53.0, 0.0],
    [0, 0, 0, 2, 0, 63.0, 0.0, -2.0, 0.0],
    [1, 0, 0, 0, 1, 63.0, 0.1, -33.0, 0.0],
    [-1, 0, 0, 0, 1, -58.0, -0.1, 32.0, 0.0],
    [-1, 0, 2, 2, 2, -59.0, 0.0, 26.0, 0.0],
    [1, 0, 2, 0, 1, -51.0, 0.0, 27.0, 0.0],
    [0, 0, 2, 2, 2, -38.0, 0.0, 16.0, 0.0],
    [2, 0, 0, 0, 0, 29.0, 0.0, -1.0, 0.0],
    [1, 0, 2, -2, 2, 29.0, 0.0, -12.0, 0.0],
    [2, 0, 2, 0, 2, -31.0, 0.0, 13.0, 0.0],
    [0, 0, 2, 0, 0, 26.0, 0.0, -1.0, 0.0],
    [-1, 0, 2, 0, 1, 21.0, 0.0, -10.0, 0.0],
    [-1, 0, 0, 2, 1, 16.0, 0.0, -8.0, 0.0],
    [1, 0, 0, -2, 1, -13.0, 0.0, 7.0, 0.0],
    [-1, 0, 2, 2, 1, -10.0, 0.0, 5.0, 0.0],
    [1, 1, 0, -2, 0, -7.0, 0.0, 0.0, 0.0],
    [0, 1, 2, 0, 2, 7.0, 0.0, -3.0, 0.0],
    [0, -1, 2, 0, 2, -7.0, 0.0, 3.0, 0.0],
    [1, 0, 2, 2, 2, -8.0, 0.0, 3.0, 0.0],
    [1, 0, 0, 2, 0, 6.0, 0.0, 0.0, 0.0],
    [2, 0, 2, -2, 2, 6.0, 0.0, -3.0, 0.0],
    [0, 0, 0, 2, 1, -6.0, 0.0, 3.0, 0.0],
    [0, 0, 2, 2, 1, -7.0, 0.0, 3.0, 0.0],
    [1, 0, 2, -2, 1, 6.0, 0.0, -3.0, 0.0],
    [0, 0, 0, -2, 1, -5.0, 0.0, 3.0, 0.0],
    [1, -1, 0, 0, 0, 5.0, 0.0, 0.0, 0.0],
    [2, 0, 2, 0, 1, -5.0, 0.0, 3.0, 0.0],
    [0, 1, 0, -2, 0, -4.0, 0.0, 0.0, 0.0],
    [1, 0, -2, 0, 0, 4.0, 0.0, 0.0, 0.0],
    [0, 0, 0, 1, 0, -4.0, 0.0, 0.0, 0.0],
    [1, 1, 0, 0, 0, -3.0, 0.0, 0.0, 0.0],
    [1, 0, 2, 0, 0, 3.0, 0.0, 0.0, 0.0],
    [1, -1, 2, 0, 2, -3.0, 0.0, 1.0, 0.0],
    [-1, -1, 2, 2, 2, -3.0, 0.0, 1.0, 0.0],
    [-2, 0, 0, 0, 1, -2.0, 0.0, 1.0, 0.0],
    [3, 0, 2, 0, 2, -3.0, 0.0, 1.0, 0.0],
    [0, -1, 2, 2, 2, -3.0, 0.0, 1.0, 0.0],
    [1, 1, 2, 0, 2, 2.0, 0.0, -1.0, 0.0],
    [-1, 0, 2, -2, 1, -2.0, 0.0, 1.0, 0.0],
    [2, 0, 0, 0, 1, 2.0, 0.0, -1.0, 0.0],
    [1, 0, 0, 0, 2, -2.0, 0.0, 1.0, 0.0],
    [3, 0, 0, 0, 0, 2.0, 0.0, 0.0, 0.0],
    [0, 0, 2, 1, 2, 2.0, 0.0, -1.0, 0.0],
    [-1, 0, 0, 0, 2, 1.0, 0.0, -1.0, 0.0],
    [1, 0, 0, -4, 0, -1.0, 0.0, 0.0, 0.0],
    [-2, 0, 2, 2, 2, 1.0, 0.0, -1.0, 0.0],
    [-1, 0, 2, 4, 2, -2.0, 0.0, 1.0, 0.0],
    [2, 0, 0, -4, 0, -1.0, 0.0, 0.0, 0.0],
    [1, 1, 2, -2, 2, 1.0, 0.0, -1.0, 0.0],
    [1, 0, 2, 2, 1, -1.0, 0.0, 1.0, 0.0],
    [-2, 0, 2, 4, 2, -1.0, 0.0, 1.0, 0.0],
    [-1, 0, 4, 0, 2, 1.0, 0.0, 0.0, 0.0],
    [1, -1, 0, -2, 0, 1.0, 0.0, 0.0, 0.0],
    [2, 0, 2, -2, 1, 1.0, 0.0, -1.0, 0.0],
    [2, 0, 2, 2, 2, -1.0, 0.0, 0.0, 0.0],
    [1, 0, 0, 2, 1, -1.0, 0.0, 0.0, 0.0],
    [0, 0, 4, -2, 2, 1.0, 0.0, 0.0, 0.0],
    [3, 0, 2, -2, 2, 1.0, 0.0, 0.0, 0.0],
    [1, 0, 2, -2, 0, -1.0, 0.0, 0.0, 0.0],
    [0, 1, 2, 0, 1, 1.0, 0.0, 0.0, 0.0],
    [-1, -1, 0, 2, 1, 1.0, 0.0, 0.0, 0.0],
    [0, 0, -2, 0, 1, -1.0, 0.0, 0.0, 0.0],
    [0, 0, 2, -1, 2, -1.0, 0.0, 0.0, 0.0],
    [0, 1, 0, 2, 0, -1.0, 0.0, 0.0, 0.0],
    [1, 0, -2, -2, 0, -1.0, 0.0, 0.0, 0.0],
    [0, -1, 2, 0, 1, -1.0, 0.0, 0.0, 0.0],
    [1, 1, 0, -2, 1, -1.0, 0.0, 0.0, 0.0],
    [1, 0, -2, 2, 0, -1.0, 0.0, 0.0, 0.0],
    [2, 0, 0, 2, 0, 1.0, 0.0, 0.0, 0.0],
    [0, 0, 2, 4, 2, -1.0, 0.0, 0.0, 0.0],
    [0, 1, 0, 1, 0, 1.0, 0.0, 0.0, 0.0],
];

# vi: expandtab shiftwidth=8
