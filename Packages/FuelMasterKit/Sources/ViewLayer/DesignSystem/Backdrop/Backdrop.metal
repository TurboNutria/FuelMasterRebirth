#include <metal_stdlib>
using namespace metal;

// The page backgrounds (see `ScreenBackdrop`), one function each, drawn by SwiftUI as fills.
//
//   position  the pixel, in points
//   bounds    the whole page, which can be larger than the view being filled: x, y, width, height
//   scroll    how far the page has scrolled, in points
//   dark      0 in light mode, 1 in dark
//   sign      the lit sign's centre, then half its width and height; zero when there's none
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
    float3 linear = linearized(max(color, 0));
    float light = luminance(linear);
    float3 paper = mix(linear, 1, saturate((0.845 - light) / (1 - min(light, 0.99))));
    float3 night = linear * min(1.0, 0.0325 / max(light, 1e-4));
    return encoded(saturate(mix(paper, night, dark)));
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

} // namespace

// Bodywork: car paint under the forecourt's lights. The page folds like a bonnet; each fold turns
// slowly from shade towards the light and ends in a crease, sharp at one side of the page and gone
// by the other. Blue hour above, the shop's warm light below.
[[stitchable]] half4 bodywork(float2 position, float4 bounds, float scroll, float dark, float4 sign) {
    Page page(bounds, scroll, dark);
    float2 q = page.place(position);
    float down = q.y + page.scroll * 0.22, x = q.x - 0.5;

    float along = down * 1.08 + 0.46 * x + 0.20 * sin(1.9 * x + 1.1 * down + 0.6) + 0.52;
    float fold = floor(along), turn = along - fold;
    float side = fmod(abs(fold), 2) < 1 ? q.x : 1 - q.x;
    float softness = mix(0.012, 0.62, smoothstep(0.10, 1.05, side));
    float facing = pow(turn, 1.35) * smoothstep(0.0, softness, 1 - turn);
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

    return dithered(legible(lit(mix(day, night, dark), q, sign, page), dark), position);
}

// Fuel film: petrol on water, stirred by slow eddies. Each channel is the interference of its own
// wavelength at the film's thickness there.
[[stitchable]] half4 film(float2 position, float4 bounds, float scroll, float dark, float4 sign) {
    Page page(bounds, scroll, dark);
    float2 q = page.place(position);
    float2 p = float2(q.x, q.y + page.scroll * 0.20) * 1.15 + float2(0.35, 0.10);
    for (int i = 1; i <= 3; ++i) {
        float k = float(i);
        p += 0.36 / k * float2(sin(1.55 * k * p.y + 1.7 * k), cos(1.35 * k * p.x + 2.3 * k));
    }
    float path = 330 + 250 * sin(p.x * 1.5 + p.y * 1.9);
    float3 interference = 0.5 - 0.5 * cos(2 * M_PI_F * path / float3(630, 540, 455));
    float3 hue = interference - luminance(interference);

    float3 day = float3(0.962, 0.958, 0.950) + hue * 0.125;
    float3 night = float3(0.050, 0.052, 0.060) + interference * float3(0.190, 0.120, 0.215);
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
                            device const float *stations, int count) {
    Page page(bounds, scroll, dark);
    float2 q = page.place(position);
    // The land is one page tall and mirrors where it ends, so a long list never runs off it.
    float tall = 2.2;
    float2 spot = float2(q.x, tall - abs(fmod(abs(q.y + page.scroll * 0.20), 2 * tall) - tall));

    float height = terrain(spot, stations, count);
    float2 slope = float2(terrain(spot + float2(0.012, 0), stations, count) - height,
                          terrain(spot + float2(0, 0.012), stations, count) - height) / 0.012;
    float3 normal = normalize(float3(-slope * 0.42, 1)), sun = normalize(float3(-0.70, -0.71, 1.25));
    float shade = dot(normal, sun) / sun.z - 1;
    // How far the nearest contour is, in points.
    float lines = height * 16, distance = abs(fract(lines - 0.5) - 0.5) * page.unit / max(16 * length(slope), 1e-3);
    float line = 1 - smoothstep(0.25, 0.95, distance);

    float3 low = mix(float3(0.840, 0.950, 0.895), float3(0.050, 0.150, 0.120), dark);
    float3 middle = mix(float3(0.970, 0.962, 0.940), float3(0.105, 0.099, 0.092), dark);
    float3 high = mix(float3(1.000, 0.905, 0.830), float3(0.215, 0.105, 0.055), dark);
    float3 color = height < 0.5 ? mix(low, middle, smoothstep(0.05, 0.5, height))
                                : mix(middle, high, smoothstep(0.5, 0.95, height));
    color = lit(color * (1 + shade * mix(0.16, 0.60, dark)), q, sign, page);
    // Room is kept for the lines on both sides of the limits, or they'd sink into them.
    color = legible(mix(mix(color, 1, 0.22), color * 0.86, dark), dark) + mix(-0.045, 0.045, dark) * line;
    return dithered(legible(color, dark), position);
}
