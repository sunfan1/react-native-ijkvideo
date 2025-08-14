#import "RCTIJKPlayerManager.h"
#import "RCTIJKPlayer.h"
#import <React/RCTBridge.h>

@implementation RCTIJKPlayerManager

RCT_EXPORT_MODULE();

@synthesize bridge = _bridge;

- (UIView *)view
{
    return [[RCTIJKPlayer alloc] initWithEventDispatcher:self.bridge.eventDispatcher];
}

- (dispatch_queue_t)methodQueue
{
    return dispatch_get_main_queue();
}

RCT_EXPORT_VIEW_PROPERTY(src, NSDictionary);
RCT_EXPORT_VIEW_PROPERTY(paused, BOOL);
RCT_EXPORT_VIEW_PROPERTY(muted, BOOL);
RCT_EXPORT_VIEW_PROPERTY(seek, int);
RCT_EXPORT_VIEW_PROPERTY(snapshotPath, NSString);
RCT_EXPORT_VIEW_PROPERTY(audioTrackIndex, int);
RCT_EXPORT_VIEW_PROPERTY(audioChannelIndex, int);
RCT_EXPORT_VIEW_PROPERTY(audioDelay, float);

RCT_EXPORT_VIEW_PROPERTY(onIJKVideoLoadStart, RCTBubblingEventBlock);
RCT_EXPORT_VIEW_PROPERTY(onIJKVideoLoad, RCTBubblingEventBlock);
RCT_EXPORT_VIEW_PROPERTY(onIJKVideoBuffer, RCTBubblingEventBlock);
RCT_EXPORT_VIEW_PROPERTY(onIJKVideoError, RCTBubblingEventBlock);
RCT_EXPORT_VIEW_PROPERTY(onIJKVideoProgress, RCTBubblingEventBlock);
RCT_EXPORT_VIEW_PROPERTY(onIJKVideoPause, RCTBubblingEventBlock);
RCT_EXPORT_VIEW_PROPERTY(onIJKVideoStop, RCTBubblingEventBlock);
RCT_EXPORT_VIEW_PROPERTY(onIJKVideoEnd, RCTBubblingEventBlock);

@end
