#import <React/RCTView.h>
//#import <AVFoundation/AVFoundation.h>
//#import <IJKMediaFrameworkWithSSL/IJKMediaFrameworkWithSSL.h>
#import <FSPlayer/FSPlayer.h>

@class RCTEventDispatcher;

@interface RCTIJKPlayer : UIView

@property (nonatomic, copy) RCTBubblingEventBlock onIJKVideoLoadStart;
@property (nonatomic, copy) RCTBubblingEventBlock onIJKVideoLoad;
@property (nonatomic, copy) RCTBubblingEventBlock onIJKVideoBuffer;
@property (nonatomic, copy) RCTBubblingEventBlock onIJKVideoError;
@property (nonatomic, copy) RCTBubblingEventBlock onIJKVideoProgress;
@property (nonatomic, copy) RCTBubblingEventBlock onIJKVideoPause;
@property (nonatomic, copy) RCTBubblingEventBlock onIJKVideoStop;
@property (nonatomic, copy) RCTBubblingEventBlock onIJKVideoEnd;
@property (nonatomic, copy) RCTBubblingEventBlock onIJKAudioLoad;

- (instancetype)initWithEventDispatcher:(RCTEventDispatcher *)eventDispatcher NS_DESIGNATED_INITIALIZER;

@end
