#import <WebKit/WebKit.h>
#import <dispatch/dispatch.h>

NS_ASSUME_NONNULL_BEGIN

@interface PolyfillsLoader : NSObject

/// Reads the bundled polyfill files off the main thread, then installs the
/// resulting user scripts on the main thread before the first navigation.
+ (void)injectPolyfillsIntoController:(WKUserContentController *)controller
                           completion:(nullable dispatch_block_t)completion;

@end

NS_ASSUME_NONNULL_END
