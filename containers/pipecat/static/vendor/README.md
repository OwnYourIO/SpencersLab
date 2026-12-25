# Vendored client bundles

Downloaded at authoring time from jsDelivr `+esm` and committed, so the
browser client has no runtime CDN dependency and needs no node build
stage. `../index.html` imports the two pipecat packages through an
import map; their jsDelivr `/npm/…/+esm` imports are rewritten to the
sibling files below. Leaf bundles are self-contained.

| File | Package | Source |
| --- | --- | --- |
| `client-js-1.20.0.js` | `@pipecat-ai/client-js@1.20.0` | https://cdn.jsdelivr.net/npm/@pipecat-ai/client-js@1.20.0/+esm |
| `websocket-transport-1.9.1.js` | `@pipecat-ai/websocket-transport@1.9.1` | https://cdn.jsdelivr.net/npm/@pipecat-ai/websocket-transport@1.9.1/+esm |
| `uuid-11.1.1.js` | `uuid@11.1.1` | https://cdn.jsdelivr.net/npm/uuid@11.1.1/+esm |
| `bowser-2.15.1.js` | `bowser@2.15.1` | https://cdn.jsdelivr.net/npm/bowser@2.15.1/+esm |
| `daily-js-0.96.0.js` | `@daily-co/daily-js@0.96.0` | https://cdn.jsdelivr.net/npm/@daily-co/daily-js@0.96.0/+esm |
| `protobuf-ts-runtime-2.11.1.js` | `@protobuf-ts/runtime@2.11.1` | https://cdn.jsdelivr.net/npm/@protobuf-ts/runtime@2.11.1/+esm |
| `x-law-0.3.1.js` | `x-law@0.3.1` | https://cdn.jsdelivr.net/npm/x-law@0.3.1/+esm |

Each bundle also carries its package, version and source URL in a
header comment above the jsDelivr banner. To refresh, re-download the
`+esm` files at the same pinned versions and re-apply the `/npm/`
import rewrites.