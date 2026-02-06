unit module Astro::Moon:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;

sub norm( Math::Angle $a --> Math::Angle ) {
        Math::Angle.new(:rad( $a.normalize(:range(POSITIVE)) ))
}

# ch 47,  position of the moon
# coefficients lifted from https://pymeeus.readthedocs.io/
# specifically Moon.html#Moon.geocentric_ecliptical_pos

# L'
sub moon-mean-longitude( $jc --> Math::Angle ) is export {
        do with horner-quartic(  218.3164477,
                              481267.88123421,
                                  -0.0015786,
                                   1/  538841,
                                   1/65194000
        ) -> &quartic {
                norm( Math::Angle.new(:deg( &quartic($jc) )) )
        }
}

# D
sub moon-sun-mean-elongation( $jc --> Math::Angle  ) is export {
        do with horner-quartic(  297.8501921,
                              445267.1114034,
                                  -0.0018819,
                                   1/   545868,
                                  -1/113065000
        ) -> &quartic {
                norm( Math::Angle.new(:deg( &quartic($jc) )) )
        }
}

# M
sub sun-mean-anomaly( $jc --> Math::Angle ) is export {
        do with horner-cubic(  357.5291092,
                             35999.0502909,
                                -0.0001536,
                                 1/24490000
        ) -> &cubic {
                norm( Math::Angle.new(:deg( &cubic($jc) )) )
        }
}

# M' - mean anomaly of Moon (found sign error in pymeeus (last coeff))
sub moon-mean-anomaly( $jc --> Math::Angle ) is export {
        do with horner-quartic(  134.9633694,
                              477198.8675055,
                                   0.0087414,
                                   1/   69699,
                                  -1/14712000
        ) -> &quartic {
                norm( Math::Angle.new(:deg( &quartic($jc) )) )
        }
}

# F - mean elong of Moon from ascending node - checked against pymeeus
sub moon-argument-of-latitude( $jc --> Math::Angle ) is export {
        do with horner-quartic(   93.2720950,
                              483202.0175233,
                                  -0.0036539,
                                  -1/  3256000,
                                   1/863310000
        ) -> &quartic {
                norm( Math::Angle.new(:deg( &quartic($jc) )) )
        }
}

# "three further arguments", p 338, ch 47 - checked against pymeeus
# Exporting only for access by testing code (also eccentricity)
# TODO set up a `sub EXPORT` to provide selectivity over this

# A1
sub perturbation-by-venus( $jc --> Math::Angle ) is export {
        do with horner-linear( 119.75, 131.849 ) -> &linear {
                norm( Math::Angle.new(:deg( &linear($jc) )) )
        }
}

# A2
sub perturbation-by-jupiter( $jc --> Math::Angle ) is export {
        do with horner-linear( 53.09, 479264.290 ) -> &linear {
                norm( Math::Angle.new(:deg( &linear($jc) )) )
        }
}

# A3
sub lat-perturb-component( $jc --> Math::Angle ) is export {
        do with horner-linear( 313.45, 481266.484 ) -> &linear {
                norm( Math::Angle.new(:deg( &linear($jc) )) )
        }
}

# eccentricity of Earth's orbit, ch 47, p 338, formula 47.6
# checked against pymeeus

# E, formula 47.6
sub earth-orbit-eccentricity( $jc ) is export {
        &(horner-quadratic( 1, -0.002516, -0.0000074 ))($jc)
}

#|[This table contains the periodic terms for the longitude (Sigma(l)) and
   distance (Sigma(r)) of the Moon. Units are 0.000001 degree for Sigma(l), and
   0.001 kilometer for Sigma(r). In Meeus' book this is Table 47.A and can be
   found in pages 339-340.
]
my constant @LR-PERIODIC-TERMS := [
    [0,  0,  1,  0, 6288774.0, -20905355.0],
    [2,  0, -1,  0, 1274027.0,  -3699111.0],
    [2,  0,  0,  0,  658314.0,  -2955968.0],
    [0,  0,  2,  0,  213618.0,   -569925.0],
    [0,  1,  0,  0, -185116.0,     48888.0],
    [0,  0,  0,  2, -114332.0,     -3149.0],
    [2,  0, -2,  0,   58793.0,    246158.0],
    [2, -1, -1,  0,   57066.0,   -152138.0],
    [2,  0,  1,  0,   53322.0,   -170733.0],
    [2, -1,  0,  0,   45758.0,   -204586.0],
    [0,  1, -1,  0,  -40923.0,   -129620.0],
    [1,  0,  0,  0,  -34720.0,    108743.0],
    [0,  1,  1,  0,  -30383.0,    104755.0],
    [2,  0,  0, -2,   15327.0,     10321.0],
    [0,  0,  1,  2,  -12528.0,         0.0],
    [0,  0,  1, -2,   10980.0,     79661.0],
    [4,  0, -1,  0,   10675.0,    -34782.0],
    [0,  0,  3,  0,   10034.0,    -23210.0],
    [4,  0, -2,  0,    8548.0,    -21636.0],
    [2,  1, -1,  0,   -7888.0,     24208.0],
    [2,  1,  0,  0,   -6766.0,     30824.0],
    [1,  0, -1,  0,   -5163.0,     -8379.0],
    [1,  1,  0,  0,    4987.0,    -16675.0],
    [2, -1,  1,  0,    4036.0,    -12831.0],
    [2,  0,  2,  0,    3994.0,    -10445.0],
    [4,  0,  0,  0,    3861.0,    -11650.0],
    [2,  0, -3,  0,    3665.0,     14403.0],
    [0,  1, -2,  0,   -2689.0,     -7003.0],
    [2,  0, -1,  2,   -2602.0,         0.0],
    [2, -1, -2,  0,    2390.0,     10056.0],
    [1,  0,  1,  0,   -2348.0,      6322.0],
    [2, -2,  0,  0,    2236.0,     -9884.0],
    [0,  1,  2,  0,   -2120.0,      5751.0],
    [0,  2,  0,  0,   -2069.0,         0.0],
    [2, -2, -1,  0,    2048.0,     -4950.0],
    [2,  0,  1, -2,   -1773.0,      4130.0],
    [2,  0,  0,  2,   -1595.0,         0.0],
    [4, -1, -1,  0,    1215.0,     -3958.0],
    [0,  0,  2,  2,   -1110.0,         0.0],
    [3,  0, -1,  0,    -892.0,      3258.0],
    [2,  1,  1,  0,    -810.0,      2616.0],
    [4, -1, -2,  0,     759.0,     -1897.0],
    [0,  2, -1,  0,    -713.0,     -2117.0],
    [2,  2, -1,  0,    -700.0,      2354.0],
    [2,  1, -2,  0,     691.0,         0.0],
    [2, -1,  0, -2,     596.0,         0.0],
    [4,  0,  1,  0,     549.0,     -1423.0],
    [0,  0,  4,  0,     537.0,     -1117.0],
    [4, -1,  0,  0,     520.0,     -1571.0],
    [1,  0, -2,  0,    -487.0,     -1739.0],
    [2,  1,  0, -2,    -399.0,         0.0],
    [0,  0,  2, -2,    -381.0,     -4421.0],
    [1,  1,  1,  0,     351.0,         0.0],
    [3,  0, -2,  0,    -340.0,         0.0],
    [4,  0, -3,  0,     330.0,         0.0],
    [2, -1,  2,  0,     327.0,         0.0],
    [0,  2,  1,  0,    -323.0,      1165.0],
    [1,  1, -1,  0,     299.0,         0.0],
    [2,  0,  3,  0,     294.0,         0.0],
    [2,  0, -1, -2,       0.0,      8752.0]
];

#|[This table contains the periodic terms for the latitude of the Moon,
   Sigma(b). Units are 0.000001 degree. In Meeus' book this is Table 47.B and
   can be found in page 341.
]
my constant @B-PERIODIC-TERMS := [
    [0,  0,  0,  1, 5128122.0],
    [0,  0,  1,  1,  280602.0],
    [0,  0,  1, -1,  277693.0],
    [2,  0,  0, -1,  173237.0],
    [2,  0, -1,  1,   55413.0],
    [2,  0, -1, -1,   46271.0],
    [2,  0,  0,  1,   32573.0],
    [0,  0,  2,  1,   17198.0],
    [2,  0,  1, -1,    9266.0],
    [0,  0,  2, -1,    8822.0],
    [2, -1,  0, -1,    8216.0],
    [2,  0, -2, -1,    4324.0],
    [2,  0,  1,  1,    4200.0],
    [2,  1,  0, -1,   -3359.0],
    [2, -1, -1,  1,    2463.0],
    [2, -1,  0,  1,    2211.0],
    [2, -1, -1, -1,    2065.0],
    [0,  1, -1, -1,   -1870.0],
    [4,  0, -1, -1,    1828.0],
    [0,  1,  0,  1,   -1794.0],
    [0,  0,  0,  3,   -1749.0],
    [0,  1, -1,  1,   -1565.0],
    [1,  0,  0,  1,   -1491.0],
    [0,  1,  1,  1,   -1475.0],
    [0,  1,  1, -1,   -1410.0],
    [0,  1,  0, -1,   -1344.0],
    [1,  0,  0, -1,   -1335.0],
    [0,  0,  3,  1,    1107.0],
    [4,  0,  0, -1,    1021.0],
    [4,  0, -1,  1,     833.0],
    [0,  0,  1, -3,     777.0],
    [4,  0, -2,  1,     671.0],
    [2,  0,  0, -3,     607.0],
    [2,  0,  2, -1,     596.0],
    [2, -1,  1, -1,     491.0],
    [2,  0, -2,  1,    -451.0],
    [0,  0,  3, -1,     439.0],
    [2,  0,  2,  1,     422.0],
    [2,  0, -3, -1,     421.0],
    [2,  1, -1,  1,    -366.0],
    [2,  1,  0,  1,    -351.0],
    [4,  0,  0,  1,     331.0],
    [2, -1,  1,  1,     315.0],
    [2, -2,  0, -1,     302.0],
    [0,  0,  1,  3,    -283.0],
    [2,  1,  1, -1,    -229.0],
    [1,  1,  0, -1,     223.0],
    [1,  1,  0,  1,     223.0],
    [0,  1, -2, -1,    -220.0],
    [2,  1, -1, -1,    -220.0],
    [1,  0,  1,  1,    -185.0],
    [2, -1, -2, -1,     181.0],
    [0,  1,  2,  1,    -177.0],
    [4,  0, -2, -1,     176.0],
    [4, -1, -1, -1,     166.0],
    [1,  0,  1, -1,    -164.0],
    [4,  0,  1, -1,     132.0],
    [1,  0, -1, -1,    -119.0],
    [4, -1,  0, -1,     115.0],
    [2, -2,  0,  1,     107.0],
];

# at this point, pymeeus normalizes the angles to positive range
# since our angle-polynomial function, and all of the subs defined above, return
# Math::Angle objects, we can just call $angle.normalize(:range(POSITIVE)) on
# each of these to accomplish this step, or when actually calling the functions
# like so:
#       my $F = Astro::Moon::moon-argument-of-latitude($jc).normalize(:range(POSITIVE));
#
# Now we can begin assembling the pieces of the lunar coordinates. Our givens are
# five subroutines (all on $T in julian centuries to at least nine sigfigs after
# the radix point) and three arrays:
#
# @B-PERIODIC-TERMS
# @LR-PERIODIC-TERMS
#
# @A                      (the "3 further arguments", which here are three
#                               subroutines stored in an array)
# L' moon-mean-longitude       (involved in perturbation due to oblateness of the Earth)
#
# D moon-sun-mean-elongation
# M sun-mean-anomaly
# M' moon-mean-anomaly
# F moon-argument-of-latitude

sub moon-long-dist-lat( $T --> List ) is export {
        do with [
                moon-sun-mean-elongation(  $T ),
                sun-mean-anomaly(          $T ),
                moon-mean-anomaly(         $T ),
                moon-argument-of-latitude( $T ),
                moon-mean-longitude(       $T ),
                perturbation-by-venus(     $T ),
                perturbation-by-jupiter(   $T ),
                lat-perturb-component(     $T ),
                earth-orbit-eccentricity(  $T ),
        ] {
                |moon-longitude-and-distance( |@$_ ), moon-latitude( |@$_ )
        }

}


#| (celestial?) longitude and distance of Moon: $T is still in Julian centuries ET
#| return values in the List are in degrees and kilometers;
#| longitude is referred to mean equinox of date
#| Meeus says the accuracy for the longitude result is within 10 arcseconds
sub moon-longitude-and-distance( Math::Angle $D,        #= mean elongation, Moon-Sun
                                 Math::Angle $M,        #= mean anomaly, Sun (elong perigee)
                                 Math::Angle $Mp,       #= mean anomaly, Moon (elong perigee)
                                 Math::Angle $F,        #= arg of latitude, (elong asc node)
                                 Math::Angle $Lp,       #= mean longitude, Moon
                                 Math::Angle $A1,       #= perturbation by Venus
                                 Math::Angle $A2,       #= perturbation by Jupiter
                                 Math::Angle $A3,       #= perturbation of Moon's latitude
                                 Real        $E,        #= eccentricity, Earth's orbit
--> List ) {
        my ($sigma-l, $sigma-r) = (0, 0);       #= sigma-l built from sine, sigma-r from cosine
        for @LR-PERIODIC-TERMS {
                my %c;          # hash of the coefficients, for example:
                                #    [2, -1, -1,  0,   57066.0,   -152138.0],
                %c< D M Mp F sin cos > = @$_;
                if %c<M>.abs > 0 { %c<sin> *= $E; %c<cos> *= $E }
                if %c<M>.abs > 1 { %c<sin> *= $E; %c<cos> *= $E }
                $sigma-l += %c<sin> * sin(
                        %c<D> * $D
                      + %c<M> * $M
                      + %c<Mp> * $Mp
                      + %c<F> * $F
                );
                $sigma-r += %c<cos> * cos(
                        %c<D> * $D
                      + %c<M> * $M
                      + %c<Mp> * $Mp
                      + %c<F> * $F
                );
        }
        $sigma-l += 3958 * sin( $A1 )
                  + 1962 * sin( $Lp - $F )
                  +  318 * sin( $A2 );

        Math::Angle.new(:deg($Lp + $sigma-l / 1000_000)),       #= degrees
        385_000.56 * $sigma-r / 1000;                           #= km
}


#| (celestial?) latitude of Moon: $T is still in Julian centuries ET
#| referred to mean equinox of date
#| Meeus says the accuracy for the latitude result is within 4 arcseconds
sub moon-latitude( Math::Angle $D,        #= mean elongation, Moon-Sun
                   Math::Angle $M,        #= mean anomaly, Sun (elong perigee)
                   Math::Angle $Mp,       #= mean anomaly, Moon (elong perigee)
                   Math::Angle $F,        #= arg of latitude, (elong asc node)
                   Math::Angle $Lp,       #= mean longitude, Moon
                   Math::Angle $A1,       #= perturbation by Venus
                   Math::Angle $A2,       #= perturbation by Jupiter
                   Math::Angle $A3,       #= perturbation of Moon's latitude
                   Real        $E,        #= eccentricity, Earth's orbit
--> Math::Angle ) {
        my $sigma-b = 0;                        #= sigma-b built from cosine
        for @B-PERIODIC-TERMS {
                my %c;          # hash of the coefficients, for example:
                                #       [1,  0, -1, -1,    -119.0],
                %c< D M Mp F sin > = @$_;
                if %c<M>.abs > 0 { %c<sin> *= $E }
                if %c<M>.abs > 1 { %c<sin> *= $E }
                $sigma-b += %c<sin> * sin(
                        %c<D> * $D
                      + %c<M> * $M
                      + %c<Mp> * $Mp
                      + %c<F> * $F
                );
        }
        $sigma-b += -2235 * sin( $Lp )
                    + 382 * sin( $A3 )
                    + 175 * sin( $A1 - $F )
                    + 175 * sin( $A1 + $F )
                    + 127 * sin( $Lp - $Mp )
                    - 115 * sin( $Lp + $Mp );

        Math::Angle.new(:deg($sigma-b / 1000_000));     #= degrees
}

#| equatorial horizontal parallax
sub moon-parallax( $distance --> Math::Angle ) is export {
        asin( 6378.14 / $distance )
}

# vi: expandtab shiftwidth=8
