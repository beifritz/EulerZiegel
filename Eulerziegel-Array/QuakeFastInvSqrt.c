//
//  QuakeFastInvSqrt.c
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 27.08.25.
//

#include "QuakeFastInvSqrt.h"

float InvSqrt(float x) {
	float xhalf = 0.5f * x;
	int i = *(int *)&x;
	i = 0x5f3759df - (i >> 1);
	x = *(float *)&i;
	x = x * (1.5f - xhalf * x * x);
	return x;
}

float Q_rsqrt(float number) {
	long i;
	float x2, y;
	const float threehalfs = 1.5F;

	x2 = number * 0.5F;
	y = number;
	i = *(long *)&y;           // evil floating point bit level hacking
	i = 0x5f3759df - (i >> 1); // what the fuck?
	y = *(float *)&i;
	y = y * (threehalfs - (x2 * y * y)); // 1st iteration

	//	y  = y * ( threehalfs - ( x2 * y * y ) );   // 2nd iteration, this can
	//be removed

	return y;
}
