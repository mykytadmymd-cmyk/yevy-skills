# Google Search structured-data gallery: per-feature reference

Companion to `schema-types.md` (which holds feature status, retirements and
the review/jurisdiction check). This file is the compact per-feature map:
what content each gallery feature applies to, Google's required properties
and the recommended ones worth knowing. Checked against
https://developers.google.com/search/docs/appearance/structured-data/search-gallery
and every feature page on 2026-12-17.

Rules that apply to all features live in `schema-types.md` ("Cross-cutting
structured-data rules"). `Required` below means Google's required properties
for that feature; a missing required property makes the item ineligible.

Doc URL pattern: `https://developers.google.com/search/docs/appearance/structured-data/<slug>`

## Ecommerce and products

- **Product (intro)** (`product`): decision hub for merchant listing vs
  product snippet vs product variants. Merchant listing = you sell it
  (Offer required); product snippet = editorial/review/aggregator pages
  (review, aggregateRating or offers); variants = one page per variant URL
  or a ProductGroup page.
- **Merchant listing** (`merchant-listing`): pages where a shopper can buy.
  `Product`: required `name`, `image` (repeated URL/ImageObject),
  `offers` (an `Offer`, not `AggregateOffer`). Recommended `brand.name`,
  `category`, `description`, `gtin|gtin8|gtin12|gtin13|gtin14|isbn`, `mpn`,
  `sku`, `review`, `aggregateRating`, `color`, `material`, `pattern`,
  `size`, `audience`, `hasAdultConsideration`, `hasCertification`,
  `inProductGroupWithID`, `isVariantOf`, `subjectOf` (3DModel).
  `Offer`: required `price` (or `priceSpecification.price`, > 0) and
  `priceCurrency` (or `priceSpecification.priceCurrency`). Recommended
  `availability`, `hasMerchantReturnPolicy`, `itemCondition`,
  `priceValidUntil`, `shippingDetails`, `url`, `validFrom`, `validThrough`.
  Pricing encodes active / strikethrough (`priceType:
  https://schema.org/StrikethroughPrice`) / member (`validForMemberTier`,
  never together) / unit prices (`referenceQuantity`). Full rules:
  **seo-ecommerce** skill.
- **Product snippet** (`product-snippet`): editorial product pages, review
  and aggregator sites. `Product`: required `name` plus at least one of
  `review`, `aggregateRating`, `offers`. Recommended `offers` (Offer or
  AggregateOffer), `review`, `aggregateRating`. A `Review` needs at least
  two statements about the product (positive and/or negative notes).
  `AggregateOffer`: required `lowPrice`, `priceCurrency`; recommended
  `highPrice`, `offerCount`.
- **Product variants** (`product-variants`): `ProductGroup` required
  `name`; recommended `productGroupID`, `hasVariant` (nested `Product`),
  `variesBy`, `brand`, `aggregateRating`, `review`, `description`, `url`.
  Each variant gets its own URL when possible.
- **Review snippet** (`review-snippet`): `Review`: required `author`,
  `itemReviewed` (unless nested) with `name`, `reviewRating.ratingValue`.
  `AggregateRating`: required `itemReviewed` (unless nested), `ratingCount`
  or `reviewCount`, `ratingValue`. Read the eligibility check in
  `schema-types.md` first: self-serving reviews earn no stars.
- **Loyalty program** (`loyalty-program`): `MemberProgram`: required
  `name`, `description`, `hasTiers` (at least one `MemberProgramTier`);
  `MemberProgramTier`: required `name`, `hasTierBenefit`.
- **Return policy** (`return-policy`): organization-level
  `MerchantReturnPolicy`: required `applicableCountry` and either
  `returnPolicyCategory` or `merchantReturnLink`. Optional richer fields:
  `merchantReturnDays`, `returnFees`, `returnMethod`,
  `returnShippingFeesAmount`, `refundType`, `restockingFee`,
  `returnLabelSource`, `returnPolicyCountry`, item-condition-specific fees
  and seasonal overrides.
- **Shipping policy** (`shipping-policy`): organization-level
  `ShippingService` + `shippingConditions` (`ShippingConditions`:
  `shippingDestination`, `shippingOrigin`, `shippingRate`, `transitTime`,
  `orderValue`, `numItems`, `weight`, `seasonalOverride`, `doesNotShip`).
  Product-level `shippingDetails` is the override, not the default.

## Organizations

- **Organization** (`organization`): no required properties. Recommended
  `name`, `url`, `logo`, `sameAs`, `contactPoint`, `address`, `email`,
  `telephone`, `legalName`, `vatID`, `taxID`, `iso6523Code`, `leiCode`,
  `duns`, `globalLocationNumber`, `foundingDate`, `numberOfEmployees`,
  `description`, `alternateName`, plus `hasMerchantReturnPolicy` and
  `hasShippingService` (the preferred place for global policies) and
  `hasMemberProgram`.
- **Local business** (`local-business`): `LocalBusiness`: required `name`,
  `address` (`PostalAddress`). Recommended `geo` (5+ decimal places),
  `openingHoursSpecification`, `telephone`, `url`, `priceRange`,
  `servesCuisine`, `menu`, `department`, and `review`/`aggregateRating`
  only for reviews about OTHER businesses. Restaurant carousel is limited
  access.
- **Employer aggregate rating** (`employer-rating`):
  `EmployerAggregateRating`: required `itemReviewed` (an `Organization`),
  `ratingValue`, and at least one of `ratingCount`/`reviewCount`.

## Content, media and reference

- **Article** (`article`): no required properties (Google's current doc).
  Recommended `headline`, `image`, `datePublished`, `dateModified`,
  `author` (`Person`/`Organization` with `name` and `url`).
- **Breadcrumb** (`breadcrumb`): `BreadcrumbList.itemListElement` is
  required; each `ListItem`: required `position` (1-based), `name`;
  `item` is the URL (last crumb may omit it). The visible trail and the
  markup must match.
- **Carousel** (`carousel`): `ItemList` required `itemListElement` (at least
  two `ListItem`). Summary pages: `position`, `url`. All-in-one pages:
  `position`, `item.name`, `item.url` (current page + anchor). Combine with
  Recipe, Course, Restaurant or Movie.
- **Dataset** (`dataset`): `Dataset`: required `name`, `description`
  (50-5000 chars); `distribution.contentUrl` for the download. Recommended
  `creator`, `citation`, `funder`, `identifier`, `isAccessibleForFree`,
  `keywords`, `license`, `measurementTechnique`, `sameAs`,
  `spatialCoverage`, `temporalCoverage`, `variableMeasured`, `version`,
  `url`, `alternateName`, `hasPart`/`isPartOf`, `includedInDataCatalog`.
  Consumed by Google Dataset Search only (no Search rich result).
- **Discussion forum** (`discussion-forum`): `DiscussionForumPosting` (or
  `SocialMediaPosting`): required `author.name`, `datePublished`, and one of
  `text`/`image`/`video`; `Comment` follows the same shape. Recommended
  `author.url`, `headline`, `url`, `comment`, `commentCount`,
  `dateModified`, `creativeWorkStatus`, `digitalSourceType`,
  `interactionStatistic`, `isPartOf`, `sharedContent`, `image`, `video`.
- **Education Q&A** (`education-qa`): `Quiz`: required `hasPart`
  (`Question`); `Question`: required `text`, `acceptedAnswer`,
  `eduQuestionType: Flashcard`. Recommended `about`,
  `educationalAlignment`.
- **Event** (`event`): required `name`, `startDate`, `location`
  (`Place` with `address`). Use a full address, not a city only.
- **Image metadata** (`image-license-metadata`): required `contentUrl` plus
  one of `creator`/`creditText`/`copyrightNotice`/`license`. Recommended
  `acquireLicensePage`, `creator.name`. IPTC photo metadata is the
  non-markup alternative.
- **Job posting** (`job-posting`): `JobPosting`: required `title`,
  `description` (full HTML), `datePosted`, `hiringOrganization`,
  `jobLocation`; `validThrough` is required when the job expires.
  Recommended `employmentType`, `baseSalary`, `identifier`, `directApply`,
  `jobLocationType` (`TELECOMMUTE`), `applicantLocationRequirements`,
  plus beta education/experience fields. Content policies apply.
- **Math solver** (`math-solvers`): `MathSolver` (co-type with
  `LearningResource`): required `potentialAction` (`SolveMathAction` with
  `mathExpression-input`, `target`), `url`, `usageInfo`. Recommended
  `inLanguage`, `assesses`, `potentialAction.eduQuestionType`.
- **Movie** (`movie`): `Movie`: required `name`, `image`. Recommended
  `dateCreated`, `director`, `aggregateRating`, `review`. For a Movie
  carousel use the ItemList shape from `carousel`.
- **Profile page** (`profile-page`): `ProfilePage`: required `mainEntity`
  (`Person`/`Organization`) with `name`. Recommended `dateCreated`,
  `dateModified`, `alternateName`, `description`, `identifier`, `image`,
  `sameAs`, `interactionStatistic`, `agentInteractionStatistic`.
- **Q&A** (`qapage`): `QAPage`: required `mainEntity` (`Question`) with
  `text`, `author`, `datePublished`, `answerCount`, and an `acceptedAnswer`
  or `suggestedAnswer` (`Answer.text` required). Recommended `author.url`,
  `upvoteCount`, `url`, `comment`, `commentCount`, `dateModified`, `image`,
  `video`, `digitalSourceType`. For user-submitted Q&A, not marketing FAQ.
- **Recipe** (`recipe`): `Recipe`: required `name`, `image`. Recommended
  `author`, `datePublished`, `description`, `prepTime`, `cookTime`,
  `totalTime`, `recipeYield`, `recipeCategory`, `recipeCuisine`,
  `recipeIngredient`, `recipeInstructions` (`HowToStep`/`HowToSection`),
  `nutrition.calories`, `video`, `aggregateRating`, `keywords`. Host
  carousel needs the ItemList shape.
- **Software app** (`software-app`): `SoftwareApplication`: required
  `name`, `offers.price`, and one of `aggregateRating`/`review`.
  Recommended `applicationCategory` (from Google's supported list),
  `operatingSystem`. `MobileApplication`/`WebApplication` subtypes are
  supported.
- **Speakable** (`speakable`): required `cssSelector` or `xPath` (not both)
  under the speakable specification. Beta.
- **Subscription and paywalled content** (`paywalled-content`): required
  `isAccessibleForFree: false` on the article/WebPage, plus
  `hasPart` (`WebPageElement`) with `cssSelector` and
  `isAccessibleForFree` per paywalled section. Never used to hide content
  from users that Google can see.
- **Vacation rental** (`vacation-rental`): `VacationRental`: required
  `containsPlace` (`Accommodation` with `occupancy`), `identifier`,
  `image` (minimum 8 photos), `name`, `latitude`, `longitude`.
- **Video** (`video`): `VideoObject`: required `name`, `thumbnailUrl`,
  `uploadDate`; recommended `contentUrl`, `description`, `duration`,
  `embedUrl`, `expires`, `creator`/`author` (`name` + `url`),
  `interactionStatistic`, `regionsAllowed`/`ineligibleRegion`, `hasPart`
  (`Clip`: `name`, `startOffset`, `url`), `publication` (`BroadcastEvent`
  for live: `startDate`, `endDate`, `isLiveBroadcast`). `SeekToAction` adds
  key moments.

## Feature notes that change a recommendation

- **Product**: merchant listing and product snippet are separate reports in
  Search Console with separate requirements. A page can be eligible for
  both only when it both sells the product and shows real reviews.
- **Review**: review snippets are per parent type; the review must be about
  the item, not a self-review of the business that controls it.
- **Article**: because there are no required properties, an incomplete
  article markup never errors in the Rich Results Test; check the
  recommended set by hand against the visible page.
- **Carousel**: must be combined with a supported item type; an ItemList
  alone is not a carousel.
- **Dataset**: no Search rich result exists; it feeds Dataset Search.
