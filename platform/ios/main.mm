// The iPhone and iPad shell: a full-screen sideways Metal view, touches, controllers, keyboard, vibration and sound.
// It only passes things in and out. The game and the engine are plain C++ and know nothing about iOS.
#import <AVFoundation/AVFoundation.h>
#import <CoreHaptics/CoreHaptics.h>
#import <GameController/GameController.h>
#import <UIKit/UIKit.h>
#include "../../engine/gfx_metal.h"
#include "../../game/game.h"

@interface MetalView : UIView
@end
@implementation MetalView
+ (Class)layerClass { return CAMetalLayer.class; }
@end

@interface GameScreen : UIViewController
- (void)pause;
- (void)resume;
@end

@implementation GameScreen {
  std::unique_ptr<GfxMtl> gfx; std::unique_ptr<Game> game; NSData* pak; MetalView* metal; CADisplayLink* link; CFTimeInterval last; NSMapTable<UITouch*, NSNumber*>* ids; int nextId;
  AVAudioEngine* audio; CHHapticEngine* haptics; f32 cap, slow, fast; int demoStep; NSString* demo;
}
- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)prefersHomeIndicatorAutoHidden { return NO; }
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures { return UIRectEdgeAll; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }
- (void)loadView { metal = [[MetalView alloc] initWithFrame:UIScreen.mainScreen.bounds]; metal.multipleTouchEnabled = YES; metal.backgroundColor = [UIColor colorNamed:@"Night"]; self.view = metal; }

- (void)viewDidLoad {
  [super viewDidLoad]; ids = [NSMapTable strongToStrongObjectsMapTable]; demo = [NSUserDefaults.standardUserDefaults stringForKey:@"demo"]; cap = 1290;
  gfx = makeGfxMetal((CAMetalLayer*)metal.layer); pak = [NSData dataWithContentsOfFile:[NSBundle.mainBundle pathForResource:@"rivers" ofType:@"pak"] options:NSDataReadingMappedIfSafe error:nil];
  NSString* saved = demo ? nil : [NSUserDefaults.standardUserDefaults stringForKey:@"rivers.save"]; game = std::make_unique<Game>(*gfx, (const u8*)pak.bytes, pak.length, saved ? str(saved.UTF8String) : str());
  if (!gfx->ready() || !game->ok) { UILabel* l = [[UILabel alloc] initWithFrame:metal.bounds]; l.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; l.textColor = UIColor.whiteColor; l.textAlignment = NSTextAlignmentCenter; l.numberOfLines = 0; l.text = gfx->ready() ? @"The world file is missing. Please install the app again." : @"This device could not start the graphics."; [metal addSubview:l]; return; }
  __weak GameScreen* me = self; bool keep = demo == nil; game->onSave = [keep](const str& s) { if (keep) [NSUserDefaults.standardUserDefaults setObject:@(s.c_str()) forKey:@"rivers.save"]; }; game->onHaptic = [me](f32 a, f32 ms) { [me buzz:a ms:ms]; };
  [self startSound]; [self startHaptics];
  link = [CADisplayLink displayLinkWithTarget:self selector:@selector(step:)]; link.preferredFrameRateRange = CAFrameRateRangeMake(30, 60, 60); [link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
  NSNotificationCenter* n = NSNotificationCenter.defaultCenter; [n addObserver:self selector:@selector(pause) name:UIApplicationWillTerminateNotification object:nil]; [n addObserver:self selector:@selector(restartSound) name:AVAudioEngineConfigurationChangeNotification object:nil]; [n addObserver:self selector:@selector(interrupted:) name:AVAudioSessionInterruptionNotification object:nil];
}

- (void)step:(CADisplayLink*)l {
  CFTimeInterval now = l.targetTimestamp; f32 dt = last > 0 ? (f32)(now - last) : 1 / 60.f; last = now; Game& g = *game; CGSize s = metal.bounds.size; if (s.width < 10 || s.height < 10) return; CGFloat k = metal.window.screen.nativeScale ?: 3; UIEdgeInsets e = metal.safeAreaInsets;
  g.W = (f32)s.width; g.H = (f32)s.height; g.dpr = (f32)k; g.inL = (f32)e.left; g.inR = (f32)e.right; g.inT = (f32)e.top; g.inB = (f32)e.bottom; g.fr.outW = (i32)std::lround(s.width * k); g.fr.outH = (i32)std::lround(s.height * k);
  f32 ms = gfx->gpuMs(); // Automatic picture quality: sharpen or soften a little so it always runs smoothly
  if (ms > 14.5f) { slow += dt; fast = 0; if (slow > 1.2f && cap > 560) { cap = std::max(560.f, std::min(cap, (f32)g.fr.outH) * .86f); slow = 0; } } else if (ms > 0 && ms < 8) { fast += dt; slow = 0; if (fast > 9 && cap < g.fr.outH) { cap = std::min(1290.f, cap * 1.12f); fast = 0; } } else slow = fast = 0; g.budgetMs = cap;
  [self readPad]; if (demo) [self playDemo]; @autoreleasepool { g.tick(dt); }
}
- (void)pause { if (!game) return; game->leaving(); link.paused = YES; [audio pause]; }
- (void)resume { if (!game || !game->ok) return; game->back(); last = 0; link.paused = NO; [self restartSound]; [haptics startAndReturnError:nil]; }

// ---- fingers
- (void)send:(NSSet<UITouch*>*)ts phase:(int)ph { if (!game) return; for (UITouch* t in ts) { NSNumber* n = [ids objectForKey:t]; if (!n) { if (ph) continue; n = @(++nextId); [ids setObject:n forKey:t]; } CGPoint p = [t locationInView:metal]; game->touch(n.intValue, ph, (f32)p.x, (f32)p.y); if (ph == 2) [ids removeObjectForKey:t]; } }
- (void)touchesBegan:(NSSet<UITouch*>*)t withEvent:(UIEvent*)e { [self send:t phase:0]; }
- (void)touchesMoved:(NSSet<UITouch*>*)t withEvent:(UIEvent*)e { [self send:t phase:1]; }
- (void)touchesEnded:(NSSet<UITouch*>*)t withEvent:(UIEvent*)e { [self send:t phase:2]; }
- (void)touchesCancelled:(NSSet<UITouch*>*)t withEvent:(UIEvent*)e { [self send:t phase:2]; }

// ---- controllers and keyboards
- (void)readPad {
  Pad p; GCExtendedGamepad* g = GCController.current.extendedGamepad; if (!g) for (GCController* c in GCController.controllers) if (c.extendedGamepad) { g = c.extendedGamepad; break; }
  if (g) { p.on = true; GCControllerButtonInput* b[16] = {g.buttonA, g.buttonB, g.buttonX, g.buttonY, g.leftShoulder, g.rightShoulder, g.leftTrigger, g.rightTrigger, g.buttonOptions, g.buttonMenu, nil, nil, g.dpad.up, g.dpad.down, g.dpad.left, g.dpad.right}; for (int i = 0; i < 16; i++) p.b[i] = b[i] ? b[i].value : 0; p.a[0] = g.leftThumbstick.xAxis.value; p.a[1] = -g.leftThumbstick.yAxis.value; p.a[2] = g.rightThumbstick.xAxis.value; p.a[3] = -g.rightThumbstick.yAxis.value; } game->pad = p;
  GCKeyboardInput* k = GCKeyboard.coalescedKeyboard.keyboardInput; auto on = [&](GCKeyCode c) { return k && [k buttonForKeyCode:c].pressed; }; bool* K = game->keys; K[B_UP] = on(GCKeyCodeKeyW) || on(GCKeyCodeUpArrow); K[B_DOWN] = on(GCKeyCodeKeyS) || on(GCKeyCodeDownArrow); K[B_LEFT] = on(GCKeyCodeKeyA) || on(GCKeyCodeLeftArrow); K[B_RIGHT] = on(GCKeyCodeKeyD) || on(GCKeyCodeRightArrow); K[B_JUMP] = on(GCKeyCodeSpacebar); K[B_USE] = on(GCKeyCodeKeyE); K[B_HUM] = on(GCKeyCodeKeyF); K[B_EAT] = on(GCKeyCodeKeyR); K[B_MAP] = on(GCKeyCodeKeyM) || on(GCKeyCodeTab); K[B_PAUSE] = on(GCKeyCodeEscape) || on(GCKeyCodeKeyP); K[B_OK] = on(GCKeyCodeReturnOrEnter); K[B_RUN] = on(GCKeyCodeLeftShift);
}

// ---- sound: the engine makes every sample itself
- (void)startSound {
  AVAudioSession* s = AVAudioSession.sharedInstance; [s setCategory:AVAudioSessionCategoryPlayback withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil]; [s setActive:YES error:nil]; audio = [AVAudioEngine new]; AVAudioFormat* f = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:48000 channels:2]; Synth* y = &game->synth;
  AVAudioSourceNode* n = [[AVAudioSourceNode alloc] initWithFormat:f renderBlock:^OSStatus(BOOL* silent, const AudioTimeStamp* t, AVAudioFrameCount c, AudioBufferList* o) { f32* L = (f32*)o->mBuffers[0].mData; f32* R = o->mNumberBuffers > 1 ? (f32*)o->mBuffers[1].mData : L; y->render(L, R, (i32)c); return noErr; }];
  [audio attachNode:n]; [audio connect:n to:audio.mainMixerNode format:f]; [self restartSound]; }
- (void)restartSound { dispatch_async(dispatch_get_main_queue(), ^{ if (self->audio && !self->audio.running && !self->link.paused) { [AVAudioSession.sharedInstance setActive:YES error:nil]; [self->audio startAndReturnError:nil]; } }); }
- (void)interrupted:(NSNotification*)n { if ([n.userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue] == AVAudioSessionInterruptionTypeEnded) [self restartSound]; }
- (void)startHaptics { if (!CHHapticEngine.capabilitiesForHardware.supportsHaptics) return; haptics = [[CHHapticEngine alloc] initAndReturnError:nil]; haptics.playsHapticsOnly = YES; haptics.autoShutdownEnabled = YES; __weak CHHapticEngine* h = haptics; haptics.resetHandler = ^{ [h startAndReturnError:nil]; }; [haptics startAndReturnError:nil]; }
- (void)buzz:(f32)a ms:(f32)ms { if (!haptics) return; NSArray* q = @[ [[CHHapticEventParameter alloc] initWithParameterID:CHHapticEventParameterIDHapticIntensity value:a], [[CHHapticEventParameter alloc] initWithParameterID:CHHapticEventParameterIDHapticSharpness value:ms < 110 ? .55f : .25f] ]; CHHapticEvent* e = ms < 110 ? [[CHHapticEvent alloc] initWithEventType:CHHapticEventTypeHapticTransient parameters:q relativeTime:0] : [[CHHapticEvent alloc] initWithEventType:CHHapticEventTypeHapticContinuous parameters:q relativeTime:0 duration:ms / 1000]; CHHapticPattern* p = [[CHHapticPattern alloc] initWithEvents:@[ e ] parameters:@[] error:nil]; [[haptics createPlayerWithPattern:p error:nil] startAtTime:0 error:nil]; }

// ---- "-demo place" on launch: used by the build machine to photograph the game
- (void)playDemo {
  Game& g = *game; demoStep++; if (demoStep == 20 && ![demo isEqual:@"title"]) { if (![demo isEqual:@"home"]) { g.S.gran = g.S.out = 1; g.S.hint = {"ride", "loot"}; } g.start(); } if (demoStep == 90) { auto at = [&](f32 x, f32 z, f32 yaw, f32 pitch) { g.leaveDen(x, z, 0, 0); g.cam.yaw = yaw; g.cam.pitch = pitch; g.cam.still = 99; g.mode = Mode::Play; }; if ([demo isEqual:@"world"]) at(10, 26, 2.6f, .16f); if ([demo isEqual:@"temple"]) at(4, -50, 0, .25f); if ([demo isEqual:@"night"]) { g.S.tod = .02f; at(60, -20, .8f, .1f); } if ([demo isEqual:@"ride"]) { at(10, 30, 0, .2f); g.S.sk[0] = 10; g.S.sk[1] = 30; g.S.sk[2] = 1.5f; g.mount(); g.cam.yaw = -.8f; g.cam.still = 99; } if ([demo isEqual:@"cave"]) g.enterDen("p2", 14, 1, nullptr, 0); if ([demo isEqual:@"map"]) { at(10, 26, 2.6f, .16f); g.openPanel(Panel::Journal); } }
  if (demoStep > 90 && [demo isEqual:@"ride"]) { g.keys[B_UP] = false; g.pad.on = false; g.bot = true; g.botX = std::sin(1.5f - g.cam.yaw) * .6f; g.botY = std::cos(1.5f - g.cam.yaw) * .6f; if (demoStep > 150) g.bot = false; } }
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@end
@interface SceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic, strong) UIWindow* window;
@end
@implementation AppDelegate
- (BOOL)application:(UIApplication*)a didFinishLaunchingWithOptions:(NSDictionary*)o { a.idleTimerDisabled = YES; return YES; }
- (UISceneConfiguration*)application:(UIApplication*)a configurationForConnectingSceneSession:(UISceneSession*)s options:(UISceneConnectionOptions*)o { UISceneConfiguration* c = [[UISceneConfiguration alloc] initWithName:@"Game" sessionRole:s.role]; c.delegateClass = SceneDelegate.class; return c; }
@end
@implementation SceneDelegate
- (void)scene:(UIScene*)s willConnectToSession:(UISceneSession*)se options:(UISceneConnectionOptions*)o { if (![s isKindOfClass:UIWindowScene.class]) return; self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene*)s]; self.window.rootViewController = [GameScreen new]; [self.window makeKeyAndVisible]; }
- (void)sceneWillResignActive:(UIScene*)s { [(GameScreen*)self.window.rootViewController pause]; }
- (void)sceneDidBecomeActive:(UIScene*)s { [(GameScreen*)self.window.rootViewController resume]; }
@end

int main(int argc, char* argv[]) { @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(AppDelegate.class)); } }
