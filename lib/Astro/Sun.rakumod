unit module Astro::Sun:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;

# for equation of time, call as Astro::Sun::mean-longitude. p 183 (ch 28) of Meeus 1998
our sub mean-longitude( $jc ) {
        angle-polynomial( $jc, 'deg', horner-quintic(
                                             280.4664567,
                                          360007.6982779,
                                               0.03032028,
                                               1/  49931,
                                              -1/  15300,
                                              -1/2000000
                               )
        );
}

# vi: expandtab shiftwidth=8
