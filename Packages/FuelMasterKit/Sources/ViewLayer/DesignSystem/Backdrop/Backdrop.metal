#include <metal_stdlib>
using namespace metal;

// The page backgrounds (see `ScreenBackdrop`), one function each, drawn by SwiftUI as fills.
//
//   position  the pixel, in points
//   bounds    the whole page, which can be larger than the view being filled: x, y, width, height
//   scroll    how far the page has scrolled, in points
//   dark      0 in light mode, 1 in dark
//   sign      the lit sign's centre, then half its width and height; zero when there's none
//   finger    where a finger is on the page, in points, and how far the page gives way to it
//   wake      where that finger was a moment ago
//   rings     running out from where fingers have lifted: x, y, age in seconds and strength each
//
// Every colour goes through `legible` last: a light page never gets darker than a relative
// luminance of 0.84, nor a dark one lighter than 0.034. At those two limits every ink the app
// writes with keeps 4.5:1, so it holds wherever the light falls.

namespace {

// The pattern's unit is a phone's width, growing with the page on iPad but never so much that a
// wide, short pane shows only a corner of it.
struct Page {
    float2 origin, size;
    float unit, scroll, dark;

    Page(float4 bounds, float scroll, float dark)
        : origin(bounds.xy), size(bounds.zw), unit(max(402.0, min(bounds.z, bounds.w * 0.6))), scroll(scroll / unit), dark(dark) {}

    float2 place(float2 point) const {
        point -= origin;
        return float2((point.x - size.x / 2) / unit + 0.5, point.y / unit);
    }
};

float luminance(float3 linear) { return dot(linear, float3(0.2126, 0.7152, 0.0722)); }
float3 linearized(float3 c) { return select(pow((c + 0.055) / 1.055, 2.4), c / 12.92, c <= 0.04045); }
float3 encoded(float3 c) { return select(1.055 * pow(c, 1 / 2.4) - 0.055, c * 12.92, c <= 0.0031308); }

float3 legible(float3 color, float dark) {
    // Clipped first: light past white is never seen, so it mustn't count towards the limit.
    float3 linear = linearized(saturate(color));
    float light = luminance(linear);
    float3 paper = mix(linear, 1, saturate((0.845 - light) / (1 - min(light, 0.99))));
    float3 night = linear * min(1.0, 0.0325 / max(light, 1e-4));
    return encoded(mix(paper, night, dark));
}

// Interleaved gradient noise, below one step of 8-bit colour, so long gradients don't band.
half4 dithered(float3 color, float2 position) {
    float grain = fract(52.9829189 * fract(dot(floor(position * 3), float2(0.06711056, 0.00583715))));
    return half4(half3(color + (grain - 0.5) / 255), 1);
}

// The sign's amber on the page around it, stretched downwards as on a polished surface.
float3 lit(float3 color, float2 q, float4 sign, Page page) {
    if (sign.z <= 0) return color;
    float2 centre = page.place(sign.xy), reach = sign.zw / page.unit;
    float2 d = max(abs(q - centre) - reach * float2(0.72, 0.6), 0.0);
    d.y *= q.y > centre.y ? 0.62 : 1.5;
    float glow = exp(-dot(d, d) * 11);
    return mix(mix(color, float3(1.000, 0.905, 0.770), glow * 0.55),
               color + float3(0.130, 0.076, 0.016) * glow, page.dark);
}

// What touches do to the page's surface at a place: how far it stands out there, which way it
// slopes, how far that shifts what's seen in it, how much light the touch brings, and how far a
// ring's edge splits it into colours, as a prism does. Measured in phone widths on every device, as
// fingers don't grow with the screen.
struct Surface { float height; float2 slope, bend; float light, prism; };

Surface touched(float2 position, float3 finger, float2 wake, device const float *rings, int count) {
    Surface surface = { 0, float2(0), float2(0), 0, 0 };
    if (finger.z != 0) {
        // A dent under the finger, drawn out to where it was: a groove that closes behind it.
        float2 d = (position - finger.xy) / 402, back = (wake - finger.xy) / 402;
        float reach = dot(back, back), along = saturate(dot(d, back) / max(reach, 1e-5));
        d -= back * along;
        // Tapered only once it's long, and smoothly, or its ends would show as cuts. It loses depth
        // faster than width, or its tail would be steep enough to shine by itself.
        float taper = smoothstep(0.0, 1.0, along) * reach / (reach + 0.01);
        float width = mix(0.19, 0.15, taper), near = dot(d, d) / (width * width);
        float depth = finger.z * exp(-near) * (1 - taper) * (1 - taper);
        surface.height -= depth;
        surface.slope = d * (2 * depth / (width * width));
        surface.bend = surface.slope * 0.022;
        surface.light += abs(finger.z) * exp(-near * 0.42) * (1 - taper);
    }
    for (int i = 0; i + 3 < count; i += 4) {
        float2 d = (position - float2(rings[i], rings[i + 1])) / 402;
        float age = rings[i + 2], away = length(d), width = 0.085 + 0.09 * age;
        // Quick at first, then slowing, and gone before it stops.
        float x = (away - 1.30 * (1 - exp(-1.25 * age))) / width;
        float swell = rings[i + 3] * exp(-x * x - 2.3 * age) * smoothstep(0.0, 0.16, age);
        surface.height += 0.5 * swell * (1 - 2 * x * x);
        float2 slope = d / max(away, 1e-4) * (0.5 * swell * x * (4 * x * x - 6) / width);
        surface.slope += slope;
        // A steep young ring bends less than it leans, or the reflection would fold over itself.
        surface.bend += slope * min(0.022, 0.28 * width * width / max(swell, 1e-4));
        surface.light += 0.45 * swell;
        surface.prism += swell * x;
    }
    return surface;
}

// A colour of the evening sky, from the blue above to the amber on the horizon, through rose:
// blue and amber mixed straight would turn grey half way.
float3 dusk(float3 above, float3 middle, float3 below, float height) {
    return height < 0.5 ? mix(above, middle, smoothstep(0.0, 0.5, height)) : mix(middle, below, smoothstep(0.5, 1.0, height));
}

} // namespace

// Bodywork: car paint under the forecourt's lights. The page folds like a bonnet; each fold turns
// slowly from shade towards the light and ends in a crease, sharp at one side of the page and gone
// by the other. Blue hour above, the shop's warm light below.
[[stitchable]] half4 bodywork(float2 position, float4 bounds, float scroll, float dark, float4 sign,
                              float3 finger, float2 wake, device const float *rings, int ringCount) {
    Page page(bounds, scroll, dark);
    float2 q = page.place(position);
    // A dent bends what the paint reflects, and its far side faces the light. That shows more by
    // day, when colour alone can't say much: the page has to stay pale.
    Surface surface = touched(position, finger, wake, rings, ringCount);
    float2 r = q + surface.bend;
    float lean = dot(surface.slope, float2(0.32, 0.95)) * mix(0.32, 0.10, dark);
    float down = r.y + page.scroll * 0.22, x = r.x - 0.5;

    float along = down * 1.08 + 0.46 * x + 0.20 * sin(1.9 * x + 1.1 * down + 0.6) + 0.52;
    float fold = floor(along), turn = along - fold;
    float side = fmod(abs(fold), 2) < 1 ? r.x : 1 - r.x;
    float softness = mix(0.012, 0.62, smoothstep(0.10, 1.05, side));
    float facing = pow(turn, 1.35) * smoothstep(0.0, softness, 1 - turn) + lean;
    // The tube light caught along the crease.
    float reach = (1 - turn - softness * 0.75) / (0.030 + softness * 0.16);
    float tube = exp(-reach * reach) * (1 - smoothstep(0.0, 0.8, side));

    float height = (position.y - page.origin.y) / page.size.y, evening = smoothstep(0.05, 0.88, height);
    float3 shade = mix(float3(0.835, 0.928, 0.990), float3(0.985, 0.922, 0.850), evening);
    float3 lightened = mix(float3(0.960, 0.982, 1.000), float3(1.000, 0.985, 0.955), evening);
    float3 day = mix(shade, lightened, facing) + 0.03 * tube;

    // Blue and amber fade out before they meet, or the middle of the page turns grey.
    float3 sky = float3(0.030, 0.140, 0.285) * (1 - smoothstep(0.0, 0.58, height));
    float3 shop = float3(0.215, 0.105, 0.010) * smoothstep(0.42, 1.0, height);
    float3 night = mix(mix(float3(0.044, 0.060, 0.092), float3(0.068, 0.060, 0.054), evening),
                       float3(0.076, 0.078, 0.084) + sky + shop, facing) + float3(0.09, 0.10, 0.11) * tube;

    // Where it's touched the paint takes the colour of the sky at that height.
    day = mix(day, dusk(float3(0.640, 0.890, 1.000), float3(1.000, 0.865, 0.930), float3(1.000, 0.860, 0.620), height), 0.95 * min(surface.light, 1.0));
    day += surface.prism * float3(0.10, 0.00, -0.12);
    night += dusk(float3(0.020, 0.125, 0.330), float3(0.170, 0.055, 0.200), float3(0.260, 0.120, 0.005), height) * surface.light;
    night += surface.prism * float3(0.07, 0.00, -0.09);

    return dithered(legible(lit(mix(day, night, dark), q, sign, page), dark), position);
}

// Fuel film: petrol on water, stirred by slow eddies. Each channel is the interference of its own
// wavelength at the film's thickness there.
[[stitchable]] half4 film(float2 position, float4 bounds, float scroll, float dark, float4 sign,
                          float3 finger, float2 wake, device const float *rings, int ringCount) {
    Page page(bounds, scroll, dark);
    float2 q = page.place(position);
    // The film gathers around a finger, in rings of colour, and shows more of it there.
    Surface surface = touched(position, finger, wake, rings, ringCount);
    float2 r = q + surface.bend;
    float2 p = float2(r.x, r.y + page.scroll * 0.20) * 1.15 + float2(0.35, 0.10);
    for (int i = 1; i <= 3; ++i) {
        float k = float(i);
        p += 0.36 / k * float2(sin(1.55 * k * p.y + 1.7 * k), cos(1.35 * k * p.x + 2.3 * k));
    }
    float path = 330 + 250 * sin(p.x * 1.5 + p.y * 1.9) - 560 * surface.height;
    path = mix(path, 80 + sqrt((path - 80) * (path - 80) + 8100), min(surface.light * 4, 1.0));
    float3 interference = 0.5 - 0.5 * cos(2 * M_PI_F * path / float3(630, 540, 455));
    float3 hue = interference - luminance(interference);

    float3 day = float3(0.962, 0.958, 0.950) + hue * (0.125 + 0.16 * min(surface.light, 1.0));
    float3 night = float3(0.050, 0.052, 0.060) + interference * float3(0.190, 0.120, 0.215) * (1 + 0.6 * surface.light);
    return dithered(legible(lit(mix(day, night, dark), q, sign, page), dark), position);
}

namespace {

// The price around a place, 0 cheap to 1 dear. `stations` holds x, y and price, three floats each.
float terrain(float2 q, device const float *stations, int count) {
    float weights = 0.004, sum = 0.002;
    for (int i = 0; i + 2 < count; i += 3) {
        float2 d = q - float2(stations[i], stations[i + 1]);
        float weight = exp(-dot(d, d) * 9);
        weights += weight;
        sum += weight * stations[i + 2];
    }
    return sum / weights + 0.035 * sin(q.x * 5.1 + 1.3 * sin(q.y * 3.7)) * cos(q.y * 4.3 + 0.8);
}

} // namespace

// Price relief: a hillside whose height is the price around each station, lit from the top left,
// with contour lines.
[[stitchable]] half4 relief(float2 position, float4 bounds, float scroll, float dark, float4 sign,
                            float3 finger, float2 wake, device const float *rings, int ringCount,
                            device const float *stations, int count) {
    Page page(bounds, scroll, dark);
    float2 q = page.place(position);
    // The land is one page tall and mirrors where it ends, so a long list never runs off it.
    float tall = 2.2;
    float2 spot = float2(q.x, tall - abs(fmod(abs(q.y + page.scroll * 0.20), 2 * tall) - tall));

    float height = terrain(spot, stations, count);
    float2 slope = float2(terrain(spot + float2(0.012, 0), stations, count) - height,
                          terrain(spot + float2(0, 0.012), stations, count) - height) / 0.012;
    // The land rises under a finger. Only its shape: the colours still say what the prices are.
    Surface surface = touched(position, finger, wake, rings, ringCount);
    float raised = height - 0.42 * surface.height;
    float2 steep = slope - 0.42 * surface.slope * page.unit / 402;
    float3 normal = normalize(float3(-(slope + (steep - slope) * 0.45) * 0.42, 1)), sun = normalize(float3(-0.70, -0.71, 1.25));
    float shade = dot(normal, sun) / sun.z - 1;
    // How far the nearest contour is, in points.
    float lines = raised * 16, distance = abs(fract(lines - 0.5) - 0.5) * page.unit / max(16 * length(steep), 1e-3);
    float line = 1 - smoothstep(0.25, 0.95, distance), touch = min(surface.light, 1.0);

    float3 low = mix(float3(0.840, 0.950, 0.895), float3(0.050, 0.150, 0.120), dark);
    float3 middle = mix(float3(0.970, 0.962, 0.940), float3(0.105, 0.099, 0.092), dark);
    float3 high = mix(float3(1.000, 0.905, 0.830), float3(0.215, 0.105, 0.055), dark);
    float3 color = height < 0.5 ? mix(low, middle, smoothstep(0.05, 0.5, height))
                                : mix(middle, high, smoothstep(0.5, 0.95, height));
    color = lit(color * (1 + shade * mix(0.16, 0.60, dark)), q, sign, page);
    // Room is kept for the lines on both sides of the limits, or they'd sink into them.
    color = legible(mix(mix(color, 1, 0.22 + 0.40 * touch), color * (0.86 + 0.25 * touch), dark), dark);
    // By a finger the lines light up, green where it's cheap and orange where it's dear.
    float3 ink = mix(float3(-0.045), float3(0.045), dark);
    float3 cheap = mix(float3(-0.30, -0.03, -0.14), float3(0.01, 0.26, 0.17), dark);
    float3 dear = mix(float3(0.00, -0.13, -0.32), float3(0.40, 0.15, 0.01), dark);
    color += line * mix(ink, mix(cheap, dear, smoothstep(0.35, 0.65, height)), touch);
    return dithered(legible(color, dark), position);
}
