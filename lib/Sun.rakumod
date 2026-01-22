unit module Sun:ver<0.1.0>:auth<codeberg:arkiuat>;
use Math::Angle;
use Math::Horner;

sub sun-mean-longitude( $jc ) is export {
        my sml-in-degrees = horner-quintic(
                   280.4664567,
                360007.6982779,
                     0.03032028,
                     1/  49931,
                    -1/  15300,
                    -1/2000000
        );
        Math::Angle.new( :deg( &sml-in-degrees( $jc ) ) )
}

# vi: expandtab shiftwidth=8
