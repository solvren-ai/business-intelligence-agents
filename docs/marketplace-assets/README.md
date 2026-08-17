# Marketplace assets

Images for the AWS Marketplace product listing. Both meet the required spec:
**780 x 439 px, 16:9, PNG, no transparency (RGB, not RGBA).**

### Listing images — "Images and videos" field
Spec: 780 x 439 px, 16:9, PNG, no transparency (RGB, not RGBA).

| File | Use |
|---|---|
| `01-architecture.png` | How it is built and where it runs |
| `02-how-it-works.png` | Buyer workflow and the measured value claims |

### Product logo — "Product logo S3 URL" field
A **separate form field** from the listing images. Spec: PNG or JPG, white or
transparent background, 120–640 px, 1:1 or 2:1 ratio.

This identifies the **product**, not the seller. It sits above the listing title
and in search results, so it must read at small sizes.

| File | Ratio | Notes |
|---|---|---|
| `product-logo-wide-640x320.png` | 2:1 | Recommended — product name is legible at listing size |
| `product-logo-square-512x512.png` | 1:1 | Use where a square avatar is required |

The mark is a target with three agent nodes converging on the bullseye: the
target account, researched by the multi-agent pipeline. Both halves of the
product name in one glyph.

Seller identity belongs on the seller profile, not here — the wide version
carries a small "by Solvren AI" line, which is the right amount of it.

Regenerate after any change:

```bash
uv run --no-project --with pillow python make_arch.py
uv run --no-project --with pillow python make_flow.py
uv run --no-project --with pillow python make_logo.py
```

The scripts are the source of truth — edit those, not the PNGs.

## Claims used in the images

Both numbers on `02-how-it-works.png` come from real runtime logs, not
estimates:

- **2–4 minutes** — an analysis of Loyalty Juggernaut ran 2m04s
  (`ANALYZE` → `ANALYZE_COMPLETE`)
- **18 sources** — `evidence_sources=18` on that run

If the pipeline changes, re-measure before reusing these figures. They are
public claims on a listing carrying the company name.

## Still needed — these cannot be generated

**A designed brand identity.** The logo here is a clean, serviceable mark built
from the product's own structure — good enough to list with, and not a
substitute for a designer if the brand matters commercially. Your seller
profile header image is an alternative if it meets the size and ratio limits.

**Product screenshots.** Real UI captures of a completed report card, the
opportunity card, and the confirmation card. A generated mockup of application
output would misrepresent the product — take these from the running app.

**Demo video.** `.mp4`, 1920x1080, 16:9, 2–3 minutes. A screen recording of one
full analysis, prompt through to both report cards, would be the single most
persuasive asset on the listing page.

## Uploading

Images upload directly in the listing form. The **logo** needs an Amazon S3
object URL:

```bash
aws s3 cp logo.png s3://<your-bucket>/marketplace/logo.png
# then make it readable and use the object URL in the form
```
