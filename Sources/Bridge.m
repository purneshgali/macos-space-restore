#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>

// Undocumented macOS operation. Fail closed if unavailable. See NOTICE.md.
@interface NSObject (SpaceMove)
- (void)performWithWMBridgeDelegate;
- (instancetype)initWithWindows:(NSArray *)windows spaceID:(uint64_t)destination;
@end
int requestMove(uint32_t number, uint64_t destination) {
    Class operation = NSClassFromString(@"SLSBridgedMoveWindowsToManagedSpaceOperation");
    // Accept only the ABI verified on the tested 64-bit macOS build.
    Method init = class_getInstanceMethod(operation, @selector(initWithWindows:spaceID:));
    Method run = class_getInstanceMethod(operation, @selector(performWithWMBridgeDelegate));
    const char *initType = init ? method_getTypeEncoding(init) : NULL;
    const char *runType = run ? method_getTypeEncoding(run) : NULL;
    if (!initType || !runType || strcmp(initType, "@32@0:8@16Q24") ||
        strcmp(runType, "v16@0:8")) return 0;
    @try {
        id action = [[operation alloc] initWithWindows:@[@(number)] spaceID:destination];
        if (!action) return 0;
        // The operation is asynchronous. Verify via a subsequent scan.
        [action performWithWMBridgeDelegate];
        return 1;
    } @catch (NSException *exception) {
        return 0;
    }
}
