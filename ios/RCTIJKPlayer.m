#import <React/RCTConvert.h>
#import "RCTIJKPlayer.h"
#import <React/RCTBridgeModule.h>
#import <React/RCTEventDispatcher.h>
#import <React/UIView+React.h>
//#import <IJKMediaFrameworkWithSSL/IJKFFMoviePlayerController.h>
#import <FSPlayer/FSPlayer.h>

#import <AVFoundation/AVFoundation.h>
#import <KTVHTTPCache/KTVHTTPCache.h>

@implementation RCTIJKPlayer
{
    RCTEventDispatcher *_eventDispatcher;
//    IJKFFMoviePlayerController *_player;
    FSPlayer *_player;

    BOOL _paused;
    BOOL _muted;
    BOOL _started;

    Float64 _progressUpdateInterval;
    id _timeObserver;
}

- (instancetype)initWithEventDispatcher:(RCTEventDispatcher *)eventDispatcher
{
    if ((self = [super init])) {
        _eventDispatcher = eventDispatcher;

        _paused = NO;
        _muted = NO;
        _started = NO;

        _progressUpdateInterval = 250;

        NSNotificationCenter *defaultCenter = [NSNotificationCenter defaultCenter];

        [defaultCenter addObserver:self
                          selector:@selector(applicationWillResignActive:)
                              name:UIApplicationWillResignActiveNotification
                            object:nil];
        [defaultCenter addObserver:self
                          selector:@selector(applicationWillEnterForeground:)
                              name:UIApplicationWillEnterForegroundNotification
                            object:nil];
        [defaultCenter addObserver:self
                          selector:@selector(loadStateDidChange:)
                              name:FSPlayerLoadStateDidChangeNotification
                            object:_player];
        [defaultCenter addObserver:self
                          selector:@selector(moviePlayBackDidFinish:)
                              name:FSPlayerDidFinishNotification
                            object:_player];
        [defaultCenter addObserver:self
                          selector:@selector(mediaIsPreparedToPlayDidChange:)
                              name:FSPlayerPlaybackStateDidChangeNotification
                            object:_player];
        [defaultCenter addObserver:self
                          selector:@selector(moviePlayBackStateDidChange:)
                              name:FSPlayerPlaybackStateDidChangeNotification
                            object:_player];
        [defaultCenter addObserver:self
                          selector:@selector(movieSeekDidComplete:)
                              name:FSPlayerDidSeekCompleteNotification
                            object:_player];
    }

    return self;
}

- (void)applicationWillResignActive:(NSNotification *)notification
{
    if (_paused)
        return;
//    if(_player && _player.isPlaying)
//        [_player pause];
//    
    _player.shouldShowHudView = NO;
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
}

- (void)applicationWillEnterForeground:(NSNotification *)notification
{
    [self applyModifiers];
}

- (void)applyModifiers
{
    if(_player && _player.isPreparedToPlay) {
        if (_muted)
            [_player setPlaybackVolume:0.0];
        else
            [_player setPlaybackVolume:1.0];
    }
    [self setPaused:_paused];
}

- (void)setPaused:(BOOL)paused
{
    if(_player && _player.isPreparedToPlay) {
        if (paused)
            [_player pause];
        else
            [_player play];
    }
    _paused = paused;
}

- (void)setMuted:(BOOL)muted
{
    _muted = muted;
    [self applyModifiers];
}

-(void)setSrc:(NSDictionary *)source
{
    // 1. 启动缓存服务器（全局只需启动一次）
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        [KTVHTTPCache proxyStart:nil];
        // 可选：设置缓存上限，例如 1GB
        [KTVHTTPCache cacheSetMaxCacheLength:1024 * 1024 * 1024 * 100l];
    });
    
    NSString* uri = [source objectForKey:@"uri"];

    // 2. 将原始 URL 转换为缓存代理 URL
    NSURL *originalURL = [NSURL URLWithString:uri];
    NSURL *url = [KTVHTTPCache proxyURLWithOriginalURL:originalURL];
    
    if(_player)
        [_player shutdown];
    _started = NO;

    NSDictionary* headers = [source objectForKey:@"headers"];
    NSString* userAgent = [source objectForKey:@"userAgent"];
//    NSURL* url = [NSURL URLWithString:uri];

    FSOptions *ijkOptions = [FSOptions optionsByDefault];
    [ijkOptions setOptionIntValue:0 forKey:@"infbuf" ofCategory:kIJKFFOptionCategoryPlayer];
    [ijkOptions setOptionIntValue:1 forKey:@"packet-buffering" ofCategory:kIJKFFOptionCategoryPlayer];
    
    // 精准 seek（解决跳不准）
    [ijkOptions setOptionIntValue:1 forKey:@"enable-accurate-seek" ofCategory:kIJKFFOptionCategoryPlayer];
    // 不丢帧，seek 更准
    [ijkOptions setOptionIntValue:0 forKey:@"framedrop" ofCategory:kIJKFFOptionCategoryPlayer];
//    // 关闭预读太大，提升响应速度
//    [ijkOptions setOptionIntValue:1024*1024 forKey:@"max-buffer-size" ofCategory:kIJKFFOptionCategoryPlayer];
    
    if(headers) {
        NSMutableArray *headerArray = [[NSMutableArray alloc] init];
        for(id key in headers)
            [headerArray addObject:[NSString stringWithFormat:@"%@: %@", key, [headers objectForKey:key] ]];
        [ijkOptions setFormatOptionValue:[headerArray componentsJoinedByString:@"\r\n"] forKey:@"headers"];
    }
    if(userAgent)
        [ijkOptions setFormatOptionValue:userAgent forKey:@"user-agent"];
    _player = [[FSPlayer alloc] initWithContentURL:url withOptions:ijkOptions];
    _player.view.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    _player.view.frame = self.bounds;
    _player.scalingMode = FSScalingModeAspectFit;
    _player.shouldAutoplay = YES;
    
    [_player setPauseInBackground:NO];
    self.autoresizesSubviews = YES;
    [self addSubview:_player.view];
    if(!_timeObserver)
        _timeObserver = [NSTimer scheduledTimerWithTimeInterval: _progressUpdateInterval / 1000
                                                         target: self
                                                       selector: @selector(onProgressUpdate)
                                                       userInfo: nil
                                                        repeats: YES];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if(self.onIJKVideoLoadStart)
            self.onIJKVideoLoadStart(@{@"src": @{
                                            @"uri": uri ? uri : [NSNull null],
                                            },
                                    @"target": self.reactTag
                                    });
        if(self.onIJKVideoBuffer)
            self.onIJKVideoBuffer(@{ @"isBuffering": [NSNumber numberWithInt:true] });
    });
    [_player prepareToPlay];
}

- (void)setSeek:(int)seekTime
{
    if(_player && _player.isPreparedToPlay)
        [_player setCurrentPlaybackTime:seekTime];
}

- (void)setAudioTrackIndex:(int)idx
{
    if(_player && _player.isPreparedToPlay) {
//        NSLog(@"setAudioTrackIndex: %d", idx);
        [_player exchangeSelectedStream:idx];
    }
}


- (void)setAudioChannelIndex:(int)idx
{
    if(_player && _player.isPreparedToPlay) {
//        NSLog(@"setAudioChannel: %d", [_player getAudioChanne]);
        [_player setAudioChannel:idx];
    }
}


- (void)setAudioDelay:(float)delay
{
    if(_player && _player.isPreparedToPlay) {
//        NSLog(@"setAudioDelay: %d", delay);
        [_player setCurrentAudioExtraDelay:delay];
    }
}

- (void)setSnapshotPath:(NSString *)snapshotPath
{
    if(_player && _player.isPlaying) {
        UIImage *image = [_player thumbnailImageAtCurrentTime];
        [UIImagePNGRepresentation(image) writeToFile:snapshotPath atomically:YES];
    }
}

- (void)onProgressUpdate
{
    if(_player && _player.isPlaying && self.onIJKVideoProgress) {
        float currentTime   = (float) [_player currentPlaybackTime];
        float duration      = (float) [_player duration];
        float remainingTime = duration - currentTime;
        float position = duration > 0 ? currentTime / duration : 0.0;
        if(currentTime >= 0 && (duration == 0 || currentTime < duration))
            self.onIJKVideoProgress(@{
                                   @"target": self.reactTag,
                                   @"currentTime": [NSNumber numberWithFloat:currentTime],
                                   @"remainingTime": [NSNumber numberWithFloat:remainingTime],
                                   @"duration":[NSNumber numberWithFloat:duration],
                                   @"position":[NSNumber numberWithFloat:position]
                                   });
    }
}

- (void)loadStateDidChange:(NSNotification*)notification
{
    //    MPMovieLoadStateUnknown        = 0,
    //    MPMovieLoadStatePlayable       = 1 << 0,
    //    MPMovieLoadStatePlaythroughOK  = 1 << 1, // Playback will be automatically started in this state when shouldAutoplay is YES
    //    MPMovieLoadStateStalled        = 1 << 2, // Playback will be automatically paused in this state, if started
    FSPlayerLoadState loadState = _player.loadState;
    if ((loadState & FSPlayerLoadStatePlaythroughOK) != 0) {
        NSLog(@"loadStateDidChange: IJKMPMovieLoadStatePlaythroughOK: %d\n", (int)loadState);
        if(self.onIJKVideoBuffer)
            self.onIJKVideoBuffer(@{ @"isBuffering": [NSNumber numberWithInt:false] });
    } else if ((loadState & FSPlayerLoadStateStalled) != 0) {
        NSLog(@"loadStateDidChange: IJKMPMovieLoadStateStalled: %d\n", (int)loadState);
        if(self.onIJKVideoBuffer)
            self.onIJKVideoBuffer(@{ @"isBuffering": [NSNumber numberWithInt:true] });
    } else {
        NSLog(@"loadStateDidChange: ???: %d\n", (int)loadState);
    }
}

- (void)moviePlayBackDidFinish:(NSNotification*)notification
{
    //    MPMovieFinishReasonPlaybackEnded,
    //    MPMovieFinishReasonPlaybackError,
    //    MPMovieFinishReasonUserExited
    int reason = [[[notification userInfo] valueForKey:FSPlayerDidFinishReasonUserInfoKey] intValue];
    switch (reason) {
        case FSFinishReasonPlaybackEnded:
            NSLog(@"playbackStateDidChange: IJKMPMovieFinishReasonPlaybackEnded: %d\n", reason);
            if(self.onIJKVideoEnd)
                self.onIJKVideoEnd(@{ @"target": self.reactTag });
            break;
        case FSFinishReasonUserExited:
            NSLog(@"playbackStateDidChange: IJKMPMovieFinishReasonUserExited: %d\n", reason);
            if(self.onIJKVideoEnd)
                self.onIJKVideoEnd(@{ @"target": self.reactTag });
            break;
        case FSFinishReasonPlaybackError:
            NSLog(@"playbackStateDidChange: IJKMPMovieFinishReasonPlaybackError: %d\n", reason);
            if(self.onIJKVideoError)
                self.onIJKVideoError(@{ @"target": self.reactTag });
            break;
        default:
            NSLog(@"playbackPlayBackDidFinish: ???: %d\n", reason);
            break;
    }
}

- (void)mediaIsPreparedToPlayDidChange:(NSNotification*)notification
{
    NSLog(@"mediaIsPreparedToPlayDidChange");
}

- (void)moviePlayBackStateDidChange:(NSNotification*)notification
{
    //    MPMoviePlaybackStateStopped,
    //    MPMoviePlaybackStatePlaying,
    //    MPMoviePlaybackStatePaused,
    //    MPMoviePlaybackStateInterrupted,
    //    MPMoviePlaybackStateSeekingForward,
    //    MPMoviePlaybackStateSeekingBackward
    switch (_player.playbackState)
    {
        case FSPlayerPlaybackStateStopped: {
            NSLog(@"IJKMPMoviePlayBackStateDidChange %d: stopped", (int)_player.playbackState);
            if(self.onIJKVideoStop)
                self.onIJKVideoStop(@{ @"target": self.reactTag });
            break;
        }
        case FSPlayerPlaybackStatePlaying: {
            NSLog(@"IJKMPMoviePlayBackStateDidChange %d: playing", (int)_player.playbackState);
            if(!_started) {
                _started = YES;
                _paused = NO;
                [self applyModifiers];
                if(self.onIJKVideoLoad) {
                    NSArray *streams = _player.monitor.mediaMeta[@"streams"];
                    self.onIJKVideoLoad(@{
                        @"target": self.reactTag,
                        @"duration": [NSNumber numberWithFloat:(float) _player.duration],
                        @"streamsCount": [NSNumber numberWithFloat:(float) streams.count],
                    });
                }
//                NSDictionary *mediaMeta = _player.monitor.mediaMeta;
//                NSArray *streams = mediaMeta[@"streams"];
//                NSLog(@"Array length: %lu", (unsigned long)streams.count);
            }
            break;
        }
        case FSPlayerPlaybackStatePaused: {
            NSLog(@"IJKMPMoviePlayBackStateDidChange %d: paused", (int)_player.playbackState);
            if(self.onIJKVideoPause)
                self.onIJKVideoPause(@{ @"target": self.reactTag });
            break;
        }
        case FSPlayerPlaybackStateInterrupted: {
            NSLog(@"IJKMPMoviePlayBackStateDidChange %d: interrupted", (int)_player.playbackState);
            break;
        }
        case FSPlayerPlaybackStateSeekingForward:
        case FSPlayerPlaybackStateSeekingBackward: {
            NSLog(@"IJKMPMoviePlayBackStateDidChange %d: seeking", (int)_player.playbackState);
            break;
        }
        default: {
            NSLog(@"IJKMPMoviePlayBackStateDidChange %d: unknown", (int)_player.playbackState);
            break;
        }
    }
}

- (void)movieSeekDidComplete:(NSNotification*)notification
{
    if(![_player isPlaying])
        [_player play];
}

#pragma mark - Lifecycle
- (void) removeFromSuperview
{
    if(_player)
        [_player shutdown];
    if(_timeObserver) {
        [_timeObserver invalidate];
        _timeObserver = nil;
    }
    _eventDispatcher = nil;
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [super removeFromSuperview];
}

@end
