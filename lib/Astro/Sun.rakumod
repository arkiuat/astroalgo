unit module Astro::Sun:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;

#| for equation of time, call as Astro::Sun::mean-longitude.
#| p 183 (ch 28) of Meeus 1998
sub mean-longitude( $jc ) is export(:test) {
        Math::Angle.new( :deg( hquintic($jc,
                                        280.4664567,
                                     360007.6982779,
                                          0.03032028,
                                          1/  49931,
                                         -1/  15300,
                                         -1/2000000
        ) ) )
}

#| cross-quarters, pp 177-8, ch 27
sub approx-cross-quarter( $year is copy ) {
    my ($cq, $jde0);
    $year -= 1/8;
    ($year, $cq) = do with $year.round(1/4) { .floor, $_ % 1 }
    $cq *= 4;
    given $year {
        when -1300 < $_ <= 1000 {
            given $cq {
                when 0 { hquartic( $year/1000,
                            1721139.29189,
                             365242.1374,
                                  0.06134,
                                  0.00111,
                                 -0.0007
                ) }
                when 1 {
                }
                when 2 {
                }
                when 3 {
                }
            }
        }
        when  1000 < $_ <= 3300 {
            given $cq {
                when 0 {
                }
                when 1 {
                }
                when 2 {
                }
                when 3 {
                }
            }
        }
    }
}

# vi: expandtab shiftwidth=4
