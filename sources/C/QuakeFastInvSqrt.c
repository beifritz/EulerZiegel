//
//  QuakeFastInvSqrt.c
//  EulerZiegel
//
//  Created by Fritz Chen on 27.08.25.
//

#include "QuakeFastInvSqrt.h"
#include <stdint.h>
#include <string.h>

// Assumes IEEE-754 32-bit float; on non-32-bit float platforms this will not work.
float InvSqrt(float x) {
	float xhalf = 0.5f * x;
	uint32_t i;
	memcpy(&i, &x, sizeof(float));
	i = 0x5f3759dfu - (i >> 1);
	memcpy(&x, &i, sizeof(float));
	x = x * (1.5f - xhalf * x * x);
	return x;
}

float Q_rsqrt(float number) {
	const float threehalfs = 1.5f;
	float x2 = number * 0.5f;
	float y = number;
	uint32_t i;
	memcpy(&i, &y, sizeof(float));
	i = 0x5f3759dfu - (i >> 1);
	memcpy(&y, &i, sizeof(float));
	y = y * (threehalfs - (x2 * y * y));
	return y;
}

/// für Swift
/*
 import Foundation

 func InvSqrt(_ x: Float) -> Float {
 let xhalf = 0.5 * x
 var i = x.bitPattern
 i = 0x5f3759df - (i >> 1)
 var result = Float(bitPattern: i)
 result = result * (1.5 - xhalf * result * result)
 return result
 }

 func Q_rsqrt(_ number: Float) -> Float {
 let threehalfs: Float = 1.5

 let x2 = number * 0.5
 var i = number.bitPattern
 i = 0x5f3759df - (i >> 1)
 var y = Float(bitPattern: i)
 y = y * (threehalfs - (x2 * y * y))

 return y
 }
 */
