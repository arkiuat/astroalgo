unit module Astro::Moon:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;
use Astro::Time;
# Ch 47,  Position of the Moon (Meeus 1998)
# Coefficients sourced from https://pymeeus.readthedocs.io
# /en/latest/_modules/pymeeus/Moon.html#Moon.geocentric_ecliptical_pos
# and checked against the book.

#| Lp - mean longitude of the Moon, p 337-8, formula 47.1
#| referred to mean equinox of date
sub longitude-mean( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg(  hquartic( $jc,
                             218.3164477,
                          481267.88123421,
                             -0.0015786,
                              1/  538841,
                              1/65194000
        ) )
}

#| D - mean elongation of the Moon, p 338, formula 47.2
#| (mean separation angle between Moon and Sun)
sub moon-from-sun-mean( Real $jc --> Math::Angle  ) is export(:test) {
        norm-deg( hquartic( $jc,
                            297.8501921,
                         445267.1114034,
                             -0.0018819,
                              1/   545868,
                             -1/113065000
        ) )
}

#| M - Sun's mean anomaly, p 338, formula 47.3
#| (heliocentric angle between Earth and its perihelion,
#| same thing as mean angle between the Sun and its perigee)
sub earth-from-perihelion-mean( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hcubic( $jc,
                          357.5291092,
                        35999.0502909,
                           -0.0001536,
                            1/24490000
        ) )
}

# Mp - Moon's mean anomaly, p 338, formula 47.4
# (mean angle between Moon and perigee)
sub moon-from-perigee-mean( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hquartic( $jc,
                            134.9633694,
                         477198.8675055,
                              0.0087414,
                              1/   69699,
                             -1/14712000  #= sign error in pymeeus
        ) )
}

# F - Moon's argument of latitude, p 338, formula 47.5
# (mean angle between Moon and node)
sub moon-from-node-mean( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hquartic( $jc,
                             93.2720950,
                         483202.0175233,
                             -0.0036539,
                             -1/  3256000,
                              1/863310000
        ) )
}

# A1 - perturbation of lunar coordinates by Venus, p 338 (& 342)
sub perturbation-by-venus( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hlinear( $jc, 119.75, 131.849 ) )
}

# A2 - perturbation of lunar longitude by Jupiter, p 338 (& 342)
sub perturbation-by-jupiter( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hlinear( $jc, 53.09, 479264.290 ) )
}

# A3 - perturbation of lunar latitude by oblateness of Earth, p 338 (& 342)
sub lat-perturb-component( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hlinear( $jc, 313.45, 481266.484 ) )
}

# E - eccentricity of Earth's orbit, p 338, formula 47.6
sub earth-orbit-eccentricity( Real $jc --> Real ) is export(:test) {
        hquadratic( $jc, 1, -0.002516, -0.0000074 )
}

#|[This table contains the periodic terms for the longitude
   (Sigma(l)) and distance (Sigma(r)) of the Moon. Units are
   0.000001 degree for Sigma(l), and 0.001 kilometer for Sigma(r).
   In Meeus' book this is Table 47.A and can be found at pp 339-340.
]
my constant @LR-PERIODIC-TERMS := [
#    D   M  Mp   F      sin        cos          <-- coefficients of the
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
   this is Table 47.B and can be found at p 341.
]
my constant @B-PERIODIC-TERMS := [
#    D   M  Mp   F      sin                     <-- coefficients of the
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

#| Wrapper sub for &moon-long-dist and &moon-latitude:
#| assembles all the arguments that the two subs have in common,
#| then returns a list of the return values of both subs.
#| $T is in Julian centuries (i.e. (JDE-J2000)/36525 where JDE is
#| JD datetime in TT)
sub moon-long-dist-lat( Real $T --> List ) is export {
        do with [ longitude-mean(            $T ),        # Lp
                  moon-from-sun-mean(        $T ),        # D  (elongation)
                  earth-from-perihelion-mean($T ),        # M  (sun  anomaly)
                  moon-from-perigee-mean(    $T ),        # Mp (moon anomaly)
                  moon-from-node-mean(       $T ),        # F  (arg of lat)
                  perturbation-by-venus(     $T ),
                  perturbation-by-jupiter(   $T ),
                  lat-perturb-component(     $T ),
                  earth-orbit-eccentricity(  $T ),
        ] {
                |moon-long-dist( |@$_ ), moon-latitude( |@$_ )
        }
}

#| applied to coeffs of the trig fxns in &moon-long-dist and &moon-latitude
#| p 338
sub sun-anomaly-adjust( Real $coeff is rw, Real $cM, Real $E ) {
        given $cM.abs {                         # coeff of Sun's anomaly
                when 1 { $coeff *= $E }
                when 2 { $coeff *= $E * $E }
        }
}

#| ecliptical longitude & distance of Moon referred to mean equinox of date,
#| accuracy of longitude within 10 arcseconds. Returned List is
#| type-heterogeneous: degrees (Math::Angle) and kilometers (Real)
#| pp 338-342
sub moon-long-dist( Math::Angle $Lp,       #= mean longitude, Moon
                    Math::Angle $D,        #= Moon-Sun sep (mean elongation)
                    Math::Angle $M,        #= Earth-perihelion sep (anomaly)
                    Math::Angle $Mp,       #= Moon-perigee sep (anomaly)
                    Math::Angle $F,        #= Moon-node sep (arg of latitude)
                    Math::Angle $A1,       #= perturbation by Venus
                    Math::Angle $A2,       #= perturbation by Jupiter
                    Math::Angle $A3,       #= perturbation in latitude
                    Real        $E,        #= eccentricity of Earth's orbit
--> List ) {
        my ($lsum, $rsum) = (0, 0);
        for @LR-PERIODIC-TERMS {
                my %c; %c< D M Mp F sin cos > = @$_;
                for %c<sin cos> { sun-anomaly-adjust( $_, %c<M>, $E ) }
                # might want to benchmark a little bit to see if
                # it makes sense to avoid multiplications by zero
                with %c<D>*$D + %c<M>*$M + %c<Mp>*$Mp + %c<F>*$F {
                        $lsum += %c<sin> * sin($_);
                        $rsum += %c<cos> * cos($_);
                }
        }
        $lsum += 3958 * sin( $A1 )
               + 1962 * sin( $Lp - $F )
               +  318 * sin( $A2 );

        $Lp + Math::Angle.new(:deg($lsum / 1000_000)),
        385_000.56 + $rsum / 1000;        # km kilometers
}


#| ecliptical latitude of Moon referred to mean equinox of date,
#| accuracy within 4 arcseconds. pp 338-342
sub moon-latitude( Math::Angle $Lp,       #= mean longitude, Moon
                   Math::Angle $D,        #= Moon-Sun sep (mean elongation)
                   Math::Angle $M,        #= Earth-perihelion sep (anomaly)
                   Math::Angle $Mp,       #= Moon-perigee sep (anomaly)
                   Math::Angle $F,        #= Moon-ascnode sep (arg of lat)
                   Math::Angle $A1,       #= perturbation by Venus
                   Math::Angle $A2,       #= perturbation by Jupiter
                   Math::Angle $A3,       #= perturbation in latitude
                   Real        $E,        #= eccentricity of Earth's orbit
--> Math::Angle ) {
        my $bsum = 0;
        for @B-PERIODIC-TERMS {
                my %c; %c< D M Mp F sin > = @$_;
                sun-anomaly-adjust( %c<sin>, %c<M>, $E );
                # might want to benchmark a little bit to see if
                # it makes sense to avoid multiplications by zero
                $bsum += %c<sin> * sin(   %c<D> * $D
                                        + %c<M> * $M
                                        + %c<Mp>* $Mp
                                        + %c<F> * $F   )
        }
        $bsum += -2235 * sin( $Lp )
                 + 382 * sin( $A3 )
                 + 175 * sin( $A1 - $F )
                 + 175 * sin( $A1 + $F )
                 + 127 * sin( $Lp - $Mp )
                 - 115 * sin( $Lp + $Mp );

        Math::Angle.new(:deg($bsum / 1000_000)) # do not use norm-deg here!
}

#| equatorial horizontal parallax, p 337
sub moon-parallax( Real $distance --> Math::Angle ) is export(:test) {
        asin( 6378.14 / $distance )
}

# vi: expandtab shiftwidth=8
