#pragma once

#ifdef __cplusplus
#include <uObjC.Foreign.h>

#else
#import <Foundation/Foundation.h>

@protocol UnoObject <NSObject>
@end

@protocol UnoArray <NSObject>
- (id)objectAtIndexedSubscript:(int)idx;
- (void)setObject:(id)obj atIndexedSubscript:(int)idx;
- (NSUInteger)count;
- (NSArray *)copyArray;
@end

#endif
