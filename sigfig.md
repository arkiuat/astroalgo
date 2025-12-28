# Math::Precision - prevent false precision by tracking significant figures

see also initial discussion at https://irclogs.raku.org/raku/2025-12-14.html

The principal goal is to prevent output containing any false
precision (while also preserving all true precision).

FIRST, let's list all the properties the class needs to support:
1. the ability to indicate that a number is exact (which we treat as
   a infinite precision so that it doesn't drag down the precision
   of a result).
2. the ability to distinguish between total precision and
   post-radix precision (as the latter is used in sums and the
   former in products)

SECOND, things the class should NOT try to do:
1. DO NOT try to prevent naked numbers.  If you do a purely dimensionless
   treatment of precision (which really has nothing to do with
   units), it can be used in a wider variety of applications that
   roll their own naked-number prevention...
2. DO NOT try to do error-tracking; just maintain accurate precision
3. DO NOT try to handle complex numbers. Any such would be built on
   top of this.
4. DO NOT try to follow precision through any computations other
   than addition and multiplication (understood to include both
   subtraction and division).  Raising a number to a power, or any
   transcendatal function, then the user is on their own to figure
   out what the precision is.

## DISTINCTIONS

We have to distinguish between two different kinds of numbers:
1. exact numbers e. g. definitional conversion ratios
2. measured numbers

Exact numbers have no effect on the precision of the result of a
calculation: some people think of this as exact numbers having
infinite precision.

Documentation should warn users that exact definitional numbers
should be entered as infinite precision, but not empirical constants
from empirical formulas: these should be entered with the precision
stated.  (For an example, see Meeus ch 2, p 21, reference to the
constant -8.93 in Mueller's formula.)

In measured numbers, we have to track two different kinds of precision:
1. post-radix precision, affecting addition
2. total precision, affecting multiplication

Exact numbers can be flagged by storing Inf in the precision
attributes.

For measured numbers, both precisions can be encoded as Real.  We
don't use Int because we are counting bits and not decimal digits:
on input, we count the number of decimal digits and multiply that
by ((log 10)/log 2) to get the attribute that we store.  On output,
we reverse that conversion to identify the place which we round
and after which we truncate.

An inflexible rule is:

    post-radix precision <= total precision

The two are equal to one another only when there are no non-zero
digits before the radix point.

## RULES

### Addition Rule (including subtraction)

Determine the place values of the least significant digits of
each addend. The largest of these (maximum could be a tie) is the place
value of the least significant digit of the result.

Short form: largest epsilon wins.

### Multiplication Rule (including division)

Determine the total precision (number of significant digits) of each of
the factors. The smallest of these (minimum could be a tie) is
the total precision of the result.

Short form: lowest precision wins.

### Rounding Rule

INCIDENTAL POINT: remember that to state integer values for units
of time to generally we must truncate and not round.  For example,
a moment given in years as approximately 2026.6 happens during the
year 2026, not 2027.

The only non-obvious point about rounding is that if the
highest-place-valued digit to be dropped is a 5 with only zero
digits after it, we "round toward even": that is, we truncate if
the digit preceding the 5 is even, and we round up if the digit
preceding the 5 is odd.

Raku, on the other hand, always rounds 5s up by default:

`say (1.5, 2.5, 3.5, 4.5).map(*.round)   # OUTPUT: (2 3 4 5)`

So we will need to roll our own implementation of this (While
Raku's behavior might be constrainable toward downward and zero-ward
rounding of 5s, I don't think there's any implementation of even-ward
in the language yet.)

Making the rounding rules user-configurable options is something
that needs to wait until after we have a minimal working
implementation.

## INTAKE/OUTPUT CONSIDERATIONS

We don't really need to track internal representation (Int vs Rat
vs Num etc) because we're taking in strings and putting out strings.
If promotion from Rat to Num loses precision, then the user should
be able to prevent this by setting `$*RAT-OVERFLOW` accordingly
where needed.

### On Intake

For the last significant digit, we have two cases:

1. only zero digits to the right of the radix point: last
   significant digit is ambiguous: it might be the last non-zero
   digit shown, or it might be any of the zero digits preceding
   the radix point. Scientific notation is one way to
   disambiguate this, but using that in Raku literals forces
   interpretation as a Num (float).
2. any non-zero digit to the right of the radix point: last
   significant digit is the last digit shown (whether zero or not)
   (Note however, that Raku requires us to terminate Rat literals
   (that happen to have integer values) with a non-significant .0
   which should not be interpreted as significant.  Will this cause
   problems?)

Epsilon (see below), the indicator of some noise in the final
digit, would a 5 in the place of the last significant digit,
preceded only by zero digits.

The first significant digit is always the first non-zero digit
stated. (Cases like rktcal's reflong must be postponed until
after we have an initial minimal implementation.)

### On Output

The only tricky bit here is forcing the output of significant
trailing zero-digits after the radix point, and this can be done
with sprintf. (Again, don't address weird edge cases like
rktcal's reflong until after we have a minimal working
implementation.)

## REPRESENTATIONS

First preference is to not touch the representation, just tuck
it into the object as originally read, along with the counts of
post-radix and total precision, either specified in the source,
or else surmised by the input algorithm.

Steve suggested using FatRat as the internal precision. However,
given that the maximum possible precisions for int64 (and Rat based
on them) and float64 respectively are 19.3 and 16.0, I think
what I'd prefer to do is to detect whenever the precision we're
working with exceeds 15, and set

       my $*RAT-OVERFLOW = FatRat;

within the lexical scope of all such operations. (Note that this
variable defaults to Num.) Alternatively, if we were to define an
UPGRADE-RAT method within Math::Precision, then we could set

       INIT $*RAT-OVERFLOW = Math::Precision;

which would cause our own method to be called (with numerator and
denominator as args) whenever overflow was about to occur (I think?
This part doesn't seem to be documented in any detail).

TLDR: First implementation will make NEITHER assumptions about NOR
manipulations of intaken values, but will only count and store
their two precisions, and produce output stated at precisions that
accurately reflect all of the intaken precisions.

## DECIMAL vs. BINARY considerations

As mentioned above under the DISTINCTIONS heading, our stored
precisions will be a count of bits, using ((log 10)/log 2) as the
conversion factor between decimal .chars and bitcount.

If we were to actually store and track all of the binary bits, it
would not free us from having to pick a rule about how to round
in the case when only a final digit needs to be rounded and it
happens to be a 5.  In binary, there are exactly two cases to
consider: either

* we have a 0 to be rounded off, and we truncate it, or
* we have a 1 to be rounded off, and rounding toward even means
  truncating it if the preceding digit is 0 or promoting it if the
  preceding digit is 1.)

Examples follow.

* 0010 rounds to 001
* 0011 rounds to 010 (e. g. dec 0.1875: up to 0.25, not down to 0.125)
* 0100 rounds to 010
* 0101 rounds to 011 (e. g. dec 0.3125: down to 0.25, not up to 0.375)
* 0110 rounds to 011
* 0111 rounds to 100 (e. g. dec 0.4375: up to 0.5, not down to 0.375)

So we stick with decimal for simplicity, and use the
round-toward-even rule on terminal 5 digits that need to be
rounded off.

## saved from EARLIER DRAFT

We always treat all input data as if it were a measured quantity;
think about whether there would ever be any exceptions to this, and
how to handle them if so. (EXCEPTION: need to indicate when a
number is exact, not measured, and therefore "infinite
precision")

(YAGNI Question: are there situations in which we need to input
significant leading zeroes?  If so, change this input definition
accordingly.  Put off addressing this until after you have an
initial implementation)

## Another point that Meeus makes about precisions

Since RA is recorded in minutes/seconds of time and declination
is record in minutes/seconds of times, and one such unit of time
corresponds to 15 such units of arc, then sexagesimal RA should
always be given with one more digit of precision in it than
sexagesimal declination, to account for the difference in units.
(Even with decimals, one hour is still 15 degrees.)


## QUESTIONS (comment removed from lib/Math/Precision.rakumod)

do we want to do role Real? (Steve thinks this should be FatRat.)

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


## from EARLIER DRAFT (delete if duped above, save below if needed)

We'll need to overload operators + - * / and any other operators
of interest (as well as adding another multi to the .round method).

What about exponentiation?  Does that follow the same rules for
products, or is there a third rule that needs to be elucidated,
distinct from the rules for sums and products?

In this class, we only do rounding in .gist and other output
methods.  No rounding is ever applied to internally stored data.
(Basically, anything requiring rounding back to actually significant
digits during an internal calculation is outside of our scope:
users of our module can implement by inserting an I/O cycle as
part of the computation.) Also and furthermore, Kahan quotes the
following "During all intermediate computations carry at least
somewhat more than twice as many sig.  digits as have been stored
in the data and are desired from the results." and says "This
recipe protects against embarrassment due to roundoff except in
direly pathological cases." So my specification of no internal
intermediate rounding should be nice and safe for anyone who is
starting with no more than 6 or 7 significant decimal digits (since
15 to 17 decimals is the max that f64 AKA double-precision, the
standard Raku Num format, supports), or a lot more than that if
purely Rat/FatRat math can be adhered to.

The class needs to track both which bits are significant, and also
from this information, determine what the furthest rightward
significant bit is in additions and subtractions.

Note some special notations: 500.0 would indicate four significant
digits, and 500 (by default interpretation) only 1, so 500.  is
allowed to show three (not four) significant digits.  But how do
we show 500 with two significant digits?  For unambiguous input
and output, we need to repurpose scientific notation, which Raku
normally restricts to Num (float) literals.  We need to use strings
with our own scientific notation to accurate convey precision
information, but which strings are not invariably treated as NumStr,
but read in as Rat or Int whenever that is possible (i.  e.  always
read into narrowest type).

### Questions about how to represent precision

In many Raku built-ins an argument often referred to as "precision"
is actually an epsilon, as in the argument to class Num's .Rat
method.  Similar is the "precision" argument to role Real's .round
method.

It's unclear how to map these directly to a count of significant
figures, but it is clear that they bear no relationship to the
number of significant figures *before* the radix point, but only
to those after.  It also seems clear that this kind of "precision"
is of great interest when tracking precisions through additions
and subtractions, where the maximum that we must not exceed is the
number of digits after the radix point, not the total number of
significant digits.

