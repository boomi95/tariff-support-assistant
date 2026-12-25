# Rate types in the tariff model
Source: Confluence

## Tiered rates
A tiered rate charges a different price as usage grows in the month. The first block, for example 0 to 500 kWh, has one price. Usage above the block has the next price. The model stores each block limit and price.
## Time of use rates
A time of use rate changes with the hour and season. Peak, off-peak and shoulder hours follow the local time of the utility, not the time zone of the customer. Weekends and public holidays normally use off-peak prices.
## Demand charges
A demand charge depends on the highest power drawn in a 15 minute interval in the month. It is measured in kW, not kWh. The calculator needs interval data. If only monthly usage is sent, the demand charge is zero.
