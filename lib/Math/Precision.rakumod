unit class Math::Precision:ver<0.1.0>:auth<codeberg:arkiuat>;
#unit module Math::Precision:ver<0.1.0>:auth<codeberg:arkiuat>;

# definitions of constants, subs, and classes go here
# 	constants and classes are "our" by default
# 	subs are "my" but can be exported

# exactness (as in defining conversion ratios, etc) indicated 
# by Inf values in .precision and .epsilon

has $!value is built;
has $!precision is built;	#= total precision, tracked in products/factors
has $!epsilon is built;		#= post-radix precision tracked in sums/diffs

submethod TWEAK(:$val) {
	# what are the appropriate params here?
}

=begin comment
QUESTIONS

do we want to do role Real?

do we want to subclass Cool?  Math::Angle does that in order to
snarf all the trig functions, but expresses some misgivings about
having done so in the doc (search for the phrase "undesirable
effects").

The big deal here is going to be *overloading* all the operators that
do addition  or multiplication of any kind (so including subtracting
and division). What about exponentiation? I think you'll have to
think that one through from scratch for yourself, because I've seen
anyone state significant-figure rules for exponentiation.

We are *storing* the precision both as the total precision (presumably
an integer number of digits) and the post-radix precision (stored
as epsilon: not a count of digits, but following the model used
by Raku in the argument to .round and similar methods). However, we want to have
new multi methods that can accept more than just the storage format.

 * total precision and post-radix precision (as another Int count, not epsilon)
 * pre-radix and post-radix precision
 * perhaps other formats

=end comment
