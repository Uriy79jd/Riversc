#pragma once
#include "gfx.h"
#import <QuartzCore/CAMetalLayer.h>
#include <memory>
struct GfxMtl : Gfx { virtual bool ready() const = 0; virtual f32 gpuMs() const = 0; };
std::unique_ptr<GfxMtl> makeGfxMetal(CAMetalLayer* layer);
