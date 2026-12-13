# Phone shell asset provenance

The unbranded contact drawer is a UI overlay. Its bezel is opaque, and the
display opening and exterior are transparent.

| Asset | Current use | Generated source | Processing |
|---|---|---|---|
| `phone_frame_flagship.png` | Single fixed contact-phone shell, rotated back to portrait | `/Users/junheelee/.codex/generated_images/019fabe6-f383-7b53-a060-7220e3ce36f4/call_Q5AeZUpaYR8DOASuE4inzUmK.png` | Built-in ImageGen, `#ff00ff` chroma removal and spill neutralization, safe crop, aspect correction, 1512×720 RGBA |

## Current runtime contract

`CommunicationPhone.gd` uses only the flagship shell as one fixed portrait
contact drawer. It has no home launcher, device store, tier, purchase, favorite,
bank, investment, leisure, or games surface. The drawer opens directly to
Messages or Contacts; the wide monthly planner and MainGame own every non-contact
system.

The flagship has 985,278 fully transparent, 30,590 partially transparent, and 72,772 opaque
pixels; all four corner alpha values are zero.

## Source prompt

### Current-generation flagship

```text
Use case: product-mockup
Asset type: Gangnam Dream in-game diegetic smartphone shell overlay, CURRENT-GENERATION FLAGSHIP device tier
Primary request: Create one unmistakably current 2026 Korean-market flagship smartphone viewed perfectly straight-on from the front, already rotated clockwise into landscape orientation. It must read immediately as a newly released premium phone, elegant and minimal, not budget, refurbished, rugged, vintage, or futuristic concept art.
Scene/backdrop: The entire area outside the physical phone AND the entire display opening inside the bezel must be one perfectly flat solid #ff00ff chroma-key color for later transparency removal. No floor plane.
Subject: A single unbranded flagship smartphone physical shell only. Extremely thin, perfectly uniform and symmetrical black screen bezel; very high screen-to-body ratio; precise flat dark graphite titanium-like side rail with subtly satin finish; flat front glass nearly flush with the frame; refined rounded corners with a modern moderate radius; one exceptionally small circular black hole-punch camera at the exact center of the LEFT short edge of the display opening because the portrait-top phone has been rotated clockwise into landscape; tiny tight side-button cut lines only. No case or bumper. The frame should be visibly slimmer and more precise than a 2-to-3-year-old premium refurbished phone.
Style/medium: Photorealistic restrained premium product render for a serious Korean social-reality game, contemporary industrial design, understated rather than flashy.
Composition/framing: Orthographic exact front elevation, modern 20:9 smartphone proportions rotated sideways, centered and perfectly level, complete device visible with even generous padding, no perspective, no three-quarter angle, no tilt.
Lighting/mood: Very subtle neutral studio edge highlight on the solid metal rail only; no cast shadow, contact shadow, glow, reflection, or gradient in the backdrop or display opening.
Color palette: Deep graphite, black, and a restrained cool titanium edge only. Never use magenta in the physical phone.
Materials/textures: Premium satin titanium-like metal, precision-machined seams, pristine new condition, flawless flat glass edge.
Constraints: Physical bezel/frame/shell only. The full screen opening must remain completely empty perfectly flat #ff00ff. The full outside background must remain completely flat #ff00ff. Crisp isolated silhouette, exactly one device. No logo, brand, UI, icons, text, wallpaper, status bar, hands, stand, cable, camera bump, rear cameras, accessories, watermark.
Avoid: thick bezel, old earpiece slit, home button, notch, pill-shaped cutout, multiple cutouts, curved waterfall display, foldable phone, rugged bumper, protective case, gaming-phone decorations, visible wear, scratches, dents, plastic seams, gold trim, bulky corners, sci-fi transparent hardware, perspective distortion, shadows, gradients or lighting variation in either chroma-key region.
```
