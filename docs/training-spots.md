# Training spots and season rotations

Admins manage training spots and spot plans under `/admin/training_spots` and `/admin/training_spot_plans`. Nothing is imported or seeded. Enter the data by hand after checking it.

## Model

- `TrainingSpot`: platform-owned place with a name, optional latitude and longitude (set together, range checked) and an optional http(s) map link.
- `TrainingSpotPlan`: platform-owned, named. It has one or more courses of the same platform, a start date, an end date and ordered spots (the rounds).
- `TrainingSpotPlan.spot_for(course:, date:)` returns the spot for that course and day, or `nil` outside every plan.

Week 1 is the Monday-to-Sunday week of the start date, week 2 uses the second spot, and so on, wrapping around. All weekdays of a week and all courses of the plan share the spot. A group that rotates in another order (women's classes) gets its own plan. Nothing is stored per occurrence.

A plan with one spot is a fixed, bounded cycle (kidz, ados, santé). Its start date can be any day. A rotation of several spots must start on a Monday.

A course can be in only one plan on any date. Saving takes a lock on the platform row so two admins cannot create overlapping plans at the same time. The database does not enforce this, so inserts that bypass the model are not covered.

## Verified public information (parkourparis.fr/horaires-adultes)

| Spot | Latitude | Longitude |
| --- | --- | --- |
| Bercy | 48.837704 | 2.379561 |
| Austerlitz | 48.846126 | 2.362819 |
| Olympiades | not stored | not stored |

The Olympiades map link (`https://maps.app.goo.gl/XGDxo3J16UDSFGbx9`) resolves to a Franprix, not the training spot. Store it, if at all, without coordinates and do not treat it as a pin.

Adult classes, published for 2 November to 20 December 2026 only, 7-day steps from Monday 2 November:

- Mixed: Bercy, Austerlitz, Olympiades.
- Women's: Austerlitz, Olympiades, Bercy.

Other groups use fixed spots per dated cycle, alternating Bercy and Austerlitz. Holidays and adult dates after 20 December 2026 are unpublished, so no plan should cover them until confirmed.
