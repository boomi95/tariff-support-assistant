# API behaviour and known limits
Source: Google Drive

## Request limits
The API accepts 60 requests per minute for each key. Above this it returns error 429. Wait for a minute or combine locations in one bulk request.
## Keys
Error 401 means that the key is wrong or expired. Customers can create a new key on the account page. Never ask a customer to send a key in a ticket.
## Date format
Dates must be in year-month-day format with a time zone. A date without a time zone is read as UTC, which can move usage into the wrong peak hour.
