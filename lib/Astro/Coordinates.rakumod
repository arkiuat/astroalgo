unit module Astro::Coordinates:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
# Transformation of Coordinates, chapter 13
# subroutine header references are formula number and page number in Meeus 1998
#
# Need to keep in mind that eventually we want to use both Math::Precision and
# Math::Angle for most of these, so don't code *too* much that will need to be
# completely reworked. Just provide a rough sketch for now, and then go back
# and finish Math::Precision (you will have a better idea of how we'll need it
# to work then).
#
# No major changes had been made to this file between Jan 25 and June, so this code
# (which hadn't gotten very far to begin) may be very stale. XXX Even more so because
# this particular module has not yet been used by any other. XXX

my Math::Angle \ε .= new: :0rad;            # obliquity (equatorial/ecliptic)

my Math::Angle \φ .= new: :0rad;           # observer's geographic latitudeg
my Math::Angle \L .= new: :0rad;           # observer's geographic longitude
my Math::Angle \θ0 .= new: :0rad;           # local sidereal time at prime meridian

my Math::Angle \θ .= new: :0rad;            # local sidereal time

# these are dependent on local time and observer's location
my Math::Angle \H .= new: :0rad;           # local hour angle, measured westward from south
my Math::Angle \h .= new: :0rad;           # altitude
my Math::Angle \A .= new: :0rad;           # azimuth, measured westward from south like hour angle


#| The coordinates in this class are independent of particular location of observer.
#| They vary in secular time, and so need to specify $equinox-date, but are independent
#| of small local time changes, unlike altitude, azimuth, LHA, etc.
class ObjCoordinate {
        has Str $equinox-standard = 'J';        # probably enum J and B?
        has Rat $equinox-date = 2000.0;         # change to correct for precession & proper motion
        has Math::Angle $.α;            # right ascension
        has Math::Angle $.δ;            # declination
        has Math::Angle $.λ;            # ecliptic longitude
        has Math::Angle $.β;            # ecliptic latitude
        has Math::Angle $.l;            # galactic longitude
        has Math::Angle $.b;            # galactic latitude

        submethod TWEAK {
                # what we want this to do is to accept any valid pair of coordinates from among
                # the three possibilities (RA-decl, ecliptic, galactic) and cache those. When one
                # of the other two possibilities are requested for the first time, they will be
                # computed at that time and cached. Subsequent requests will be filled from the
                # cache.
                # SO FAR THOUGH e. g. method horizontal just assumes that $!α and $!δ are going
                # to be there, so maybe you need to populate these automatically if the object is
                # initialized with any other pair of "equivalent" coords.
        }

        #| ecliptic coordinates: ecliptical longitude and ecliptical latitude (ch 13, p 93)
        method ecliptic( --> List ) {
                without $!λ and $!β {
                        with   $!α and $!δ {
                                $!λ = atan2( $!α.sin * ε.cos + $!δ.tan * ε.sin,   $!α.cos );
                                $!β = asin(  $!δ.sin * ε.cos - $!δ.cos * ε.sin * $!α.sin );
                        }
                      # orwith $galcoords { }
                }
                $!λ, $!β;
        }

        #| equatorial coordinates: right ascension and declination (ch 13, p 93)
        method equatorial( --> List ) {
                without $!α and $!δ {
                        with   $!λ and $!β {
                                $!α = atan2( $!λ.sin * ε.cos - $!β.tan * ε.sin,   $!λ.cos );
                                $!δ = asin(  $!β.sin * ε.cos + $!β.cos * ε.sin * $!λ.sin );
                        }
                      # orwith $galcoords { }
                }
                $!α, $!δ;
        }

        #| call as .hour-angle(θ)  or as .hour-angle($theta0 - $L), ch 13, p 92
        method hour-angle( Math::Angle \θ --> Math::Angle ) {
                θ - self.α
        }

        #| horizontal coordinates: azimuth and altitude (p 93)
        method horizontal( Math::Angle \φ,      #= geographic latitude
                           Math::Angle \θ,      #= local sidereal time
                           Bool :$azi-from-north = False,
        --> List ) {
                do with self.hour-angle(θ) {
                        atan2( .sin,  .cos * φ.sin - self.δ.tan * φ.cos )               # azimuth
                         + $azi-from-north ?? Math::Angle.new(:rad( π ))
                                           !! 0,
                        asin(  φ.sin * self.δ.sin +  φ.cos * self.δ.cos * .cos )        # altitude
                }
        }

        #| ha-equatorial returns local hour-angle and declination (ch 13, p 94)
        method ha-equatorial( Math::Angle \φ,      #= geographic latitude
                              Math::Angle $azimuth,
                              Math::Angle $altitude,
        --> List ) {
                ...
        }
}

my ObjCoordinate $galactic-north .= new(
        Math::Angle.new(:12hour :49min),  #= RA of galactic North point
        Math::Angle.new(:deg( 27.4 ) )    #= decl of galactic North point
);


# vi: expandtab shiftwidth=8
