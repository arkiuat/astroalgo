unit module Astro::Moon:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;

sub norm( Math::Angle $a --> Math::Angle ) {
        Math::Angle.new(:rad( $a.normalize(:range(POSITIVE)) ))
}

# ch 47,  position of the moon
# coefficients lifted from https://pymeeus.readthedocs.io/
# specifically Moon.html#Moon.geocentric_ecliptical_pos

#| Lp - mean longitude of the Moon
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

#| D - the separation angle between Moon and Sun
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

#| M - the separation angle between the Sun and its perigee
sub sun-mean-anomaly( $jc --> Math::Angle ) is export {
        do with horner-cubic(  357.5291092,
                             35999.0502909,
                                -0.0001536,
                                 1/24490000
        ) -> &cubic {
                norm( Math::Angle.new(:deg( &cubic($jc) )) )
        }
}

# Mp - separation angle between Moon and perigee
sub moon-mean-anomaly( $jc --> Math::Angle ) is export {
        do with horner-quartic(  134.9633694,
                              477198.8675055,
                                   0.0087414,
                                   1/   69699,
                                  -1/14712000  #= sign error in pymeeus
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

#|[This table contains the periodic terms for the longitude
   (Sigma(l)) and distance (Sigma(r)) of the Moon. Units are
   0.000001 degree for Sigma(l), and 0.001 kilometer for Sigma(r).
   In Meeus' book this is Table 47.A and can be found in pages
   339-340.
]
my constant @LR-PERIODIC-TERMS := [
    [0,  0,  1,  0, 6288774, -20905355],
    [2,  0, -1,  0, 1274027,  -3699111],
    [2,  0,  0,  0,  658314,  -2955968],
    [0,  0,  2,  0,  213618,   -569925],
    [0,  1,  0,  0, -185116,     48888],
    [0,  0,  0,  2, -114332,     -3149],
    [2,  0, -2,  0,   58793,    246158],
    [2, -1, -1,  0,   57066,   -152138],
    [2,  0,  1,  0,   53322,   -170733],
    [2, -1,  0,  0,   45758,   -204586],
    [0,  1, -1,  0,  -40923,   -129620],
    [1,  0,  0,  0,  -34720,    108743],
    [0,  1,  1,  0,  -30383,    104755],
    [2,  0,  0, -2,   15327,     10321],
    [0,  0,  1,  2,  -12528,         0],
    [0,  0,  1, -2,   10980,     79661],
    [4,  0, -1,  0,   10675,    -34782],
    [0,  0,  3,  0,   10034,    -23210],
    [4,  0, -2,  0,    8548,    -21636],
    [2,  1, -1,  0,   -7888,     24208],
    [2,  1,  0,  0,   -6766,     30824],
    [1,  0, -1,  0,   -5163,     -8379],
    [1,  1,  0,  0,    4987,    -16675],
    [2, -1,  1,  0,    4036,    -12831],
    [2,  0,  2,  0,    3994,    -10445],
    [4,  0,  0,  0,    3861,    -11650],
    [2,  0, -3,  0,    3665,     14403],
    [0,  1, -2,  0,   -2689,     -7003],
    [2,  0, -1,  2,   -2602,         0],
    [2, -1, -2,  0,    2390,     10056],
    [1,  0,  1,  0,   -2348,      6322],
    [2, -2,  0,  0,    2236,     -9884],
    [0,  1,  2,  0,   -2120,      5751],
    [0,  2,  0,  0,   -2069,         0],
    [2, -2, -1,  0,    2048,     -4950],
    [2,  0,  1, -2,   -1773,      4130],
    [2,  0,  0,  2,   -1595,         0],
    [4, -1, -1,  0,    1215,     -3958],
    [0,  0,  2,  2,   -1110,         0],
    [3,  0, -1,  0,    -892,      3258],
    [2,  1,  1,  0,    -810,      2616],
    [4, -1, -2,  0,     759,     -1897],
    [0,  2, -1,  0,    -713,     -2117],
    [2,  2, -1,  0,    -700,      2354],
    [2,  1, -2,  0,     691,         0],
    [2, -1,  0, -2,     596,         0],
    [4,  0,  1,  0,     549,     -1423],
    [0,  0,  4,  0,     537,     -1117],
    [4, -1,  0,  0,     520,     -1571],
    [1,  0, -2,  0,    -487,     -1739],
    [2,  1,  0, -2,    -399,         0],
    [0,  0,  2, -2,    -381,     -4421],
    [1,  1,  1,  0,     351,         0],
    [3,  0, -2,  0,    -340,         0],
    [4,  0, -3,  0,     330,         0],
    [2, -1,  2,  0,     327,         0],
    [0,  2,  1,  0,    -323,      1165],
    [1,  1, -1,  0,     299,         0],
    [2,  0,  3,  0,     294,         0],
    [2,  0, -1, -2,       0,      8752]
];

#|[This table contains the periodic terms for the latitude of
   the Moon, Sigma(b). Units are 0.000001 degree. In Meeus' book
   this is Table 47.B and can be found in page 341.
]
my constant @B-PERIODIC-TERMS := [
    [0,  0,  0,  1, 5128122],
    [0,  0,  1,  1,  280602],
    [0,  0,  1, -1,  277693],
    [2,  0,  0, -1,  173237],
    [2,  0, -1,  1,   55413],
    [2,  0, -1, -1,   46271],
    [2,  0,  0,  1,   32573],
    [0,  0,  2,  1,   17198],
    [2,  0,  1, -1,    9266],
    [0,  0,  2, -1,    8822],
    [2, -1,  0, -1,    8216],
    [2,  0, -2, -1,    4324],
    [2,  0,  1,  1,    4200],
    [2,  1,  0, -1,   -3359],
    [2, -1, -1,  1,    2463],
    [2, -1,  0,  1,    2211],
    [2, -1, -1, -1,    2065],
    [0,  1, -1, -1,   -1870],
    [4,  0, -1, -1,    1828],
    [0,  1,  0,  1,   -1794],
    [0,  0,  0,  3,   -1749],
    [0,  1, -1,  1,   -1565],
    [1,  0,  0,  1,   -1491],
    [0,  1,  1,  1,   -1475],
    [0,  1,  1, -1,   -1410],
    [0,  1,  0, -1,   -1344],
    [1,  0,  0, -1,   -1335],
    [0,  0,  3,  1,    1107],
    [4,  0,  0, -1,    1021],
    [4,  0, -1,  1,     833],
    [0,  0,  1, -3,     777],
    [4,  0, -2,  1,     671],
    [2,  0,  0, -3,     607],
    [2,  0,  2, -1,     596],
    [2, -1,  1, -1,     491],
    [2,  0, -2,  1,    -451],
    [0,  0,  3, -1,     439],
    [2,  0,  2,  1,     422],
    [2,  0, -3, -1,     421],
    [2,  1, -1,  1,    -366],
    [2,  1,  0,  1,    -351],
    [4,  0,  0,  1,     331],
    [2, -1,  1,  1,     315],
    [2, -2,  0, -1,     302],
    [0,  0,  1,  3,    -283],
    [2,  1,  1, -1,    -229],
    [1,  1,  0, -1,     223],
    [1,  1,  0,  1,     223],
    [0,  1, -2, -1,    -220],
    [2,  1, -1, -1,    -220],
    [1,  0,  1,  1,    -185],
    [2, -1, -2, -1,     181],
    [0,  1,  2,  1,    -177],
    [4,  0, -2, -1,     176],
    [4, -1, -1, -1,     166],
    [1,  0,  1, -1,    -164],
    [4,  0,  1, -1,     132],
    [1,  0, -1, -1,    -119],
    [4, -1,  0, -1,     115],
    [2, -2,  0,  1,     107],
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
# Lp moon-mean-longitude       (involved in perturbation due to oblateness of the Earth)
#
# D moon-sun-mean-elongation
# M sun-mean-anomaly
# Mp moon-mean-anomaly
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
                |moon-long-dist( |@$_ ), moon-latitude( |@$_ )
        }
}

sub sun-anomaly-adjust($coeff is rw, $cM, $E) {
        given $cM.abs {
                when 1 { $coeff *= $E }
                when 2 { $coeff *= $E * $E }
        }
}

#| celestial longitude (& distance) of Moon referred to mean equinox of date
#| Meeus says the accuracy for the longitude result is within 10 arcseconds
#| the returned List is type-heterogeneous: degrees (Math::Angle) and
#|                                          kilometers (Real);
#| $T is in Julian centuries ET
sub moon-long-dist( Math::Angle $D,        #= Moon-Sun sep (mean elongation)
                    Math::Angle $M,        #= Earth-perihelion sep (anomaly)
                    Math::Angle $Mp,       #= Moon-perigee sep (anomaly)
                    Math::Angle $F,        #= Moon-node sep (arg of latitude)
                    Math::Angle $Lp,       #= mean longitude, Moon
                    Math::Angle $A1,       #= perturbation by Venus
                    Math::Angle $A2,       #= perturbation by Jupiter
                    Math::Angle $A3,       #= perturbation in latitude
                    Real        $E,        #= eccentricity of Earth's orbit
--> List ) {
        my ($lsum, $rsum) = (0, 0);
        for @LR-PERIODIC-TERMS {
                my %c; %c< D M Mp F sin cos > = @$_;
                for %c<sin cos> { sun-anomaly-adjust( $_, %c<M>, $E ) }
                with %c<D>*$D + %c<M>*$M + %c<Mp>*$Mp + %c<F>*$F {
                        $lsum += %c<sin> * sin($_);
                        $rsum += %c<cos> * cos($_);
                }
        }
        $lsum += 3958 * sin( $A1 )
               + 1962 * sin( $Lp - $F )
               +  318 * sin( $A2 );

        Math::Angle.new(:deg($Lp + $lsum / 1000_000)),
        385_000.56 + $rsum / 1000;      # km kilometers
}

# XXX defined for bug-hunting
sub moon-lsum-dist( Math::Angle $D,        #= Moon-Sun sep (mean elongation)
                    Math::Angle $M,        #= Earth-perihelion sep (anomaly)
                    Math::Angle $Mp,       #= Moon-perigee sep (anomaly)
                    Math::Angle $F,        #= Moon-node sep (arg of latitude)
                    Math::Angle $Lp,       #= mean longitude, Moon
                    Math::Angle $A1,       #= perturbation by Venus
                    Math::Angle $A2,       #= perturbation by Jupiter
                    Math::Angle $A3,       #= perturbation in latitude
                    Real        $E,        #= eccentricity of Earth's orbit
--> List ) is export {
        my ($lsum, $rsum) = (0, 0);
        for @LR-PERIODIC-TERMS {
                my %c; %c< D M Mp F sin cos > = @$_;
                for %c<sin cos> { sun-anomaly-adjust( $_, %c<M>, $E ) }
                with %c<D>*$D + %c<M>*$M + %c<Mp>*$Mp + %c<F>*$F {
                        $lsum += %c<sin> * sin($_);
                        $rsum += %c<cos> * cos($_);
                }
        }
        $lsum += 3958 * sin( $A1 )
               + 1962 * sin( $Lp - $F )
               +  318 * sin( $A2 );

        Math::Angle.new(:deg($lsum / 1000_000)),
        385_000.56 + $rsum / 1000;      # km kilometers
}


#| celestial latitude of Moon referred to mean equinox of date
#| Meeus says the accuracy for the latitude result is within 4 arcseconds
#| $T in Julian centuries ET
sub moon-latitude( Math::Angle $D,        #= Moon-Sun sep (mean elongation)
                   Math::Angle $M,        #= Earth-perihelion sep (anomaly)
                   Math::Angle $Mp,       #= Moon-perigee sep (anomaly)
                   Math::Angle $F,        #= Moon-ascnode sep (arg of lat)
                   Math::Angle $Lp,       #= mean longitude, Moon
                   Math::Angle $A1,       #= perturbation by Venus
                   Math::Angle $A2,       #= perturbation by Jupiter
                   Math::Angle $A3,       #= perturbation in latitude
                   Real        $E,        #= eccentricity of Earth's orbit
--> Math::Angle ) is export { # XXX temporary export for bughunting
        my $bsum = 0;
        for @B-PERIODIC-TERMS {
                my %c; %c< D M Mp F sin > = @$_;
                sun-anomaly-adjust( %c<sin>, %c<M>, $E );
                $bsum += %c<sin> * sin( %c<D> * $D
                                      + %c<M> * $M
                                      + %c<Mp>* $Mp
                                      + %c<F> * $F  )
        }
        $bsum += -2235 * sin( $Lp )
                 + 382 * sin( $A3 )
                 + 175 * sin( $A1 - $F )
                 + 175 * sin( $A1 + $F )
                 + 127 * sin( $Lp - $Mp )
                 - 115 * sin( $Lp + $Mp );

        Math::Angle.new(:deg($bsum / 1000_000));
}

#| equatorial horizontal parallax
sub moon-parallax( $distance --> Math::Angle ) is export {
        asin( 6378.14 / $distance )
}

# vi: expandtab shiftwidth=8
