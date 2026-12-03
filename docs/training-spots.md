# Training spots and season rotations

The migration adds Bercy, Austerlitz and Olympiades to the existing Parkour Paris platform. It leaves existing spots with those names unchanged. Admins can edit the spots under `/admin/training_spots` and configure their date ranges and rotations under `/admin/training_spot_plans`.

## Model

- `TrainingSpot`: platform-owned place with a name, optional latitude and longitude (set together, range checked) and an optional http(s) map link.
- `TrainingSpotPlan`: platform-owned, named. It has one or more courses of the same platform, a start date, an end date and ordered spots (the rounds).
- `TrainingSpotPlan.spot_for(course:, date:)` returns the spot for that course and day, or `nil` outside every plan.

Week 1 is the Monday-to-Sunday week of the start date, week 2 uses the second spot, and so on, wrapping around. All weekdays of a week and all courses of the plan share the spot. A group that rotates in another order (women's classes) gets its own plan. Nothing is stored per occurrence.

A plan can start on any day. The first spot applies from the start date through Sunday, then the rotation advances each Monday. A plan with one spot stays there for the full date range.

A course can be in only one plan on any date. Saving takes a lock on the platform row so two admins cannot create overlapping plans at the same time. The database does not enforce this, so inserts that bypass the model are not covered.

## Verified public information (parkourparis.fr/horaires-adultes)

| Spot | Latitude | Longitude |
| --- | --- | --- |
| Bercy | 48.837704 | 2.379561 |
| Austerlitz | 48.846126 | 2.362819 |
| Olympiades (published Franprix map pin) | 48.8261972 | 2.3650053 |

The [published Olympiades map link](https://maps.app.goo.gl/XGDxo3J16UDSFGbx9) resolves to this Franprix pin. These are the shop's coordinates; the site does not identify a separate training area.

Adult classes, published for 2 November to 20 December 2026 only, 7-day steps from Monday 2 November:

- Mixed: Bercy, Austerlitz, Olympiades.
- Women's: Austerlitz, Olympiades, Bercy.

The published [Ados](https://www.parkourparis.fr/horaires-ados), [Kidz](https://www.parkourparis.fr/horaires-kidz) and [Santé](https://www.parkourparis.fr/horaires-sante) schedules use one spot per cycle:

- Bercy: 7 September to 18 October 2026.
- Austerlitz: 2 November to 19 December 2026 for Ados; through 20 December for Kidz and Santé.
- Bercy: 4 January to 7 February 2027.
- Austerlitz: 22 February to 4 April 2027.
- Bercy: 19 April to 27 June 2027.

Leave gaps between the published cycles and adult dates after 20 December 2026 unconfigured until confirmed.

The plan backfill uses these published dates for active Parkour Paris courses with matching titles and weekdays. It skips courses with an existing plan that overlaps the published period, and it skips the Saturday adult class because the adult schedule only lists the 19:00–20:30 groups.
