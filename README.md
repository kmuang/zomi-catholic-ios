# Zomi Catholic for iOS

Open ZomiCatholic.xcodeproj, select ZomiCatholic and an iPhone or iPad simulator, then Run. Requires iOS 17 or later. For a physical device, select your development team in Signing & Capabilities.

## Website source

The app bundles the React interface from https://github.com/kmuang/zomi-catholic at commit bbdac8ca1e8d30abe36b5736162ed4459a5289c1, corresponding to https://zomi-catholic.vercel.app/.

WebsiteSource contains editable source and its locked dependencies. Web contains the compiled site copied into the app bundle. The original layout, styling, tabs, hymn data, prayers, reader controls, and images are preserved. DM Sans and Instrument Serif are bundled locally. The native toolbar was removed.

Native adaptations: the Add to Home Screen prompt is hidden because the app is already installed; offline readiness starts enabled because the content is bundled. External links open via iOS. Site preferences use WebKit's persistent website storage. The app uses a local hymnal://app origin and needs no server for its bundled content.

## Updating content

In WebsiteSource run npm ci followed by npm run build. Replace the contents of Web with WebsiteSource/dist and rebuild the iOS app. Live website changes do not automatically update the bundled copy.

Your supplied local church logo remains the app icon. The 1024px icon was upscaled from the supplied 512px image.
