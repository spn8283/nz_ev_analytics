**nz_ev_analytics**
are there enough public charging stations for the electric vehicles registered in New Zealand, and are they in the right places?

This case study is to find answer where there are enough public charging stations around the New Zealand against vehicle registered and are there incorrect spots

I have split this task into two separate tasks one is data engineering and one is data analytics

**Data engineering**
This can be determined after looking at the data so first step is to architect the solution from the dbt snowflake pov as it's clear requirement from the case study

I have went for medallion architecture
- LAND_RAW it's lending area where source data can be ingested using snowflake stage via DBT and it's materialised as a table
- STAGE this is transformation layer and it's materialises of you
- CORE this is also transformation layer it's hold fact and dimension and materialise as a table
- PRESENT this is final area where reporting data can be picked up and it is materialised as a view

**Data analytics**
To answer the question I have looked at it from two sides. First is it enough, which means is the number of public chargers keeping up with the number of EVs on the road. Second is it in the right places, which means are the chargers spread where the EVs are registered.

What I have counted as an EV
Only plug in light vehicles are counted, that is BEV (battery electric) and PHEV (plug in hybrid) and vehicle type passenger car/van or goods van/ute. Ordinary petrol hybrids are left out as they never plug in so they do not need a charger. BEV is used as the main number because PHEV can still run on petrol so they rely less on public chargers. PHEV is shown next to it.

What I have counted as supply
Only operative connectors are counted, inoperative and unknown are left out. A site can have many connectors so I have used connectors and not sites as the main number. Rapid is 50 kW and above.

How I have measured it
- BEVs per connector, this is the main number. Higher means more pressure on each charger.
- EVs per 1,000 people and connectors per 10,000 people by district, so big and small districts can be compared fairly. Population is from Stats NZ estimates as at 30 June 2026.
- Running totals by year from 2015, to see if chargers have grown at the same speed as EVs.

How the district is worked out
The vehicle register has the district (TLA) of the owner. Chargers only have an address, there is no district. So I have used the postcode in the address and matched it to the district where most vehicles with that postcode are registered. If there is no postcode I have looked for the district name in the address. Anything not matched is shown as Unknown and counted on the data quality page.

Power BI report
- Overview, EVs vs connectors over time and BEVs per connector by year
- Gaps by district, table and top 10 districts with most BEVs per connector, and EV uptake vs charger supply
- Charger map, every site by size and speed
- Data quality, what was excluded or fixed and how many rows

Findings
- As at 31 May 2026 there are 95,948 BEVs and 47,140 PHEVs against 1,591 operative public connectors with a known opening date, which is 60.3 BEVs per connector. Adding the connectors with no opening date, there are at least 1,792 operative connectors in districts I could match.
- Chargers did not keep up. From 2018 to 2020 it was steady at around 34 BEVs per connector. From 2021 to 2023 EVs grew much faster than chargers (BEVs went from 16,420 to 71,168 but connectors only from 485 to 1,086), so the ratio went up to 65.5. In 2024 EV numbers slowed down and more chargers opened, so it came back to 56. Since then it has been around 56 to 60, which is still nearly double what it was in 2020.
- The districts with the most pressure are Upper Hutt city (135.5 BEVs per connector), Hastings district (133.0) and Manawatu district (118.5), then Palmerston North, Dunedin and Auckland. Auckland is the biggest gap in numbers, 42,721 BEVs with only 382 connectors (111.8 per connector).
- 2 districts have no public connector at all, Ōtorohanga district (23 BEVs) and Chatham Islands territory (no BEVs).
- Chargers are not in the right places when you compare to where EVs are. Rural and tourist route districts like Kaikoura (1.6 BEVs per connector), Mackenzie (1.8), Waitomo and Wairoa (2.8) and Westland (3.6) have a lot of chargers for very few local EVs. These are probably for people travelling through, so a low number here is not bad. The real gaps are the cities and big towns where most EVs live.

Limitations
- District is where the owner lives, not where the car is driven or charged.
- Most charging happens at home, so public chargers are not the full picture.
- Postcode to district is a best match, not exact. 35 sites could not be matched and 201 EVs have no district, both are shown as Unknown. With boundary files this can be done by latitude and longitude.
- 2026 is a part year up to 31 May.
- 91 sites have no first operational date and 1 site has a date in 2030, they are in today's total but not in the timeline. 1 site was outside NZ and is excluded.
- 101 connector groups are inoperative or unknown and are not counted as supply. 75 are labelled DC but are socketed plugs, so speed is taken from kW not the label.
- 200 vehicles had the district spelt AUKLAND, these are corrected to Auckland.
- The count is connectors not sites, one site can have many connectors.

**Queries used**
`select * from ev_analytics.present.national_by_year order by calendar_year;`
`select district_name, bevs, operative_connectors, bevs_per_connector from ev_analytics.present.district_summary where not is_unknown order by bevs_per_connector desc nulls first;`
`select * from ev_analytics.present.data_quality order by check_order;`