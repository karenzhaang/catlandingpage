# FoodLens

An iOS app for deciding what to eat when the amount of money is a specific,
usually small number.

Photograph what is in the cupboard, or scan a receipt, and say what there is to
spend. FoodLens turns that into meals that fit under the number, a shopping list
with prices attached, and a map of food banks, pantries, community fridges and
markets nearby. It explains what the food gives a body, and it never grades
anyone for what they are eating.

## The demo, in ninety seconds

1. **Kitchen tab.** Photograph three things: a bag of rice, a can of beans, an
   onion. Vision recognizes them on the device, and the review screen lets you
   fix anything it got wrong.
2. **Budget.** Tap the budget card, type a number, say how many people.
3. **Make a plan.** Meals appear with a cost per serving, a shopping list, and a
   note about what each one gives you.
4. **Nearby tab.** Food banks, pantries, fridges and EBT groceries around you,
   each with a plain sentence about what happens when you walk in.

The whole flow works with the network off. See "Two planners" below.

## Building it

Open `FoodLens.xcodeproj` in Xcode 16 or newer and run on iOS 17 or newer.
Camera work needs a device; everything else runs in the simulator, including
receipt OCR against a photo in the library.

Tests: `Cmd U`, or

```sh
xcodebuild test -project FoodLens.xcodeproj -scheme FoodLens \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

The project file was written by hand rather than generated, so if a future Xcode
dislikes it, regenerate it from the checked in XcodeGen spec:

```sh
brew install xcodegen && xcodegen generate
```

## How it is put together

```
FoodLens/
  App/          FoodLensApp, RootView, the one time welcome
  Models/       Ingredient, Budget, DietaryNeeds, Meal, MealPlan, FoodResource
  Services/     Vision, OCR, both planners, MapKit search, the Claude client
  Features/     Kitchen, Plan, Nearby, Settings
  Design/       Palette, cards, chips, a wrapping layout
FoodLensTests/  Planner rules, receipt parsing, vocabulary, request shape, tone
relay/          A small server that holds the API key, so the app does not
```

### Seeing the food

`IngredientRecognizer` runs two Vision requests over one image:
`VNClassifyImageRequest` for whole foods, and `VNRecognizeTextRequest` for the
words on packaging, which is how "black beans" comes off a can that the
classifier only sees as a cylinder. Results are filtered through
`FoodVocabulary`, a deliberately short list of food words, because a
hallucinated ingredient costs somebody a bus fare.

`ReceiptScanner` reads a grocery receipt with the same text request and pulls out
item names and prices. Prices from a person's own receipt beat any estimate the
app can make.

Nothing is uploaded. The photo is read in memory and never written to disk.

### Two planners

`MealPlanner` tries Claude first and falls back to the on-device planner if
anything at all goes wrong. Somebody who opened this app because money is tight
should never get an error screen instead of dinner.

- **`ClaudeMealPlanner`** posts to the Messages API with `claude-opus-5`,
  adaptive thinking, and `output_config.format` set to a JSON Schema, so the
  reply decodes straight into `MealPlan` with no parsing guesswork. The system
  prompt is the app's voice: dietary needs are hard rules, prices are real shelf
  prices, no calorie counts, no moralizing, and resource suggestions are phrased
  as options rather than instructions. Swift has no official Anthropic SDK, so
  `ClaudeClient` speaks raw HTTP over `URLSession`.
- **`OnDeviceMealPlanner`** scores a small hand written recipe library against
  what is in the kitchen and what things cost, and returns a plan with no network
  at all. This is the default until a relay is configured, and it is what the
  demo runs on in a room with bad wifi.

### The API key

There is no key in the app, and there is no way to put one in a release build.
`ClaudeClient` points at a relay you host, which adds the key server side.
`relay/server.js` is a dependency free example of that relay. In debug builds
only, an `ANTHROPIC_API_KEY` in the scheme environment enables a direct call for
local work.

Only words are sent when a plan is requested: the ingredient names, the budget,
the dietary needs, the equipment. Never a photo, never a location, never anything
that names a person.

### Finding places

`FoodResourceService` runs one `MKLocalSearch` per phrase, one at a time, since
MapKit throttles bursts and an empty result here reads as "there is nothing near
you", which is the worst thing this app could say. Results are relabelled by
name, so a place found under "grocery store" but called "Northside Food Bank"
lands in the right category. Hours and eligibility are not in map data, so the
app shows a phone number and a line about calling ahead rather than inventing
opening times. With location off, the map shows four openly fictional example
places, labelled as examples, with directions disabled.

## The rule the tests enforce

Nutrition is described, never graded. `NonJudgmentalLanguage` holds the list of
phrases the app will not say, and `ToneTests` runs every recipe, every nutrition
note, every resource description and the system prompt through it. Copy that
drifts back toward shaming people fails the build.

There are no calorie counts anywhere, on purpose.

## What is not built

- No offline map tiles, so the Nearby tab needs a connection even though the
  planner does not.
- Costs are national ballpark estimates in `FoodVocabulary`. A receipt scan is
  the only source of real local prices, and the app does not yet feed those
  prices back into the estimator.
- Resource categories come from map search phrases, which is imprecise. A real
  deployment should sit on a curated feed such as a local 211 dataset.
- English only.
