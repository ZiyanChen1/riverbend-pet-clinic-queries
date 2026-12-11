USE [RiverbendPetClinic];
GO
--Q1. Every scheduled appointment for today and the next 6 days: date and time, clinic, pet, species, 
--main contact’s name and phone, and vet, in time order.

SELECT AppointmentDate,AppointmentTime,A.ClinicID,ClinicName,A.PetID,PetName,Species,
CONCAT(Client.FirstName,' ',Client.LastName) AS Clientname,ShelterName,Client.PhoneNumber,CONCAT(V.FirstName,' ',V.LastName) AS Vetname
FROM Clinic JOIN Appointment A ON Clinic.ClinicID=A.ClinicID
JOIN Pet P ON A.PetID=P.PetID
JOIN PetOwner PO ON P.PetID=PO.PetID
JOIN Client ON PO.ClientID=Client.ClientID
JOIN Veterinarian V ON A.VeterinarianID=V.VeterinarianID
WHERE AppointmentDate <=CAST(DATEADD(day,6,GETDATE())AS Date) AND AppointmentDate>=CAST(GETDATE() AS date)
AND AppointmentStatus='Scheduled' AND IsPrimaryContact=1
ORDER BY AppointmentDate,AppointmentTime
-- For shelter clients, the contact name appears in ShelterName (Clientname is blank).

-- Hand check for Q1: every appointment in the 7-day window, any status
SELECT AppointmentID, AppointmentDate, AppointmentTime,
       PetID, VeterinarianID, ClinicID, AppointmentStatus
FROM Appointment
WHERE AppointmentDate BETWEEN CAST(GETDATE() AS date)
      AND DATEADD(day, 6, CAST(GETDATE() AS date))
ORDER BY AppointmentDate, AppointmentTime;

--Q2. Pets that have never had a completed appointment.

SELECT P.PetID,PetName
FROM Pet P 
WHERE PetID NOT IN (SELECT PetID FROM Appointment WHERE AppointmentStatus='Completed')
-- NOT IN is safe here because Appointment.PetID is NOT NULL, so the subquery never returns NULL.

-- Hand check for Q2: number of completed appointments per pet
SELECT P.PetID, P.PetName,
       COUNT(A.AppointmentID) AS CompletedCount
FROM Pet P
LEFT JOIN Appointment A
       ON P.PetID = A.PetID
      AND A.AppointmentStatus = 'Completed'
GROUP BY P.PetID, P.PetName
ORDER BY CompletedCount, P.PetID;

--Q3. Revenue by service category for each month, based on what clients were actually charged.

SELECT YEAR(AppointmentDate) AS Yeardate,MONTH(AppointmentDate) AS Monthdate,Category,SUM(PriceCharged*Quantity) AS Revenue
FROM Appointment A JOIN AppointmentService APS ON A.AppointmentID=APS.AppointmentID
JOIN Service S ON S.ServiceID=Aps.ServiceID
WHERE A.AppointmentStatus='Completed'
GROUP BY YEAR(AppointmentDate),MONTH(AppointmentDate),Category
ORDER BY Yeardate, Monthdate,Category
-- Revenue = Quantity x PriceCharged (actual price at the time of the visit), grouped by visit month.
-- Only Completed appointments count as revenue, so services on other statuses are excluded.
-- Hand check for Q3: list every Vaccine service in October 2026
SELECT A.AppointmentID,
       A.AppointmentDate,
       S.ServiceName,
       S.Category,
       APS.Quantity,
       APS.PriceCharged,
       APS.Quantity * APS.PriceCharged AS LineTotal
FROM Appointment A
JOIN AppointmentService APS ON A.AppointmentID = APS.AppointmentID
JOIN Service S ON S.ServiceID = APS.ServiceID
WHERE YEAR(A.AppointmentDate) = 2026
  AND MONTH(A.AppointmentDate) = 10
  AND S.Category = 'Vaccine'
  AND A.AppointmentStatus = 'Completed'
ORDER BY A.AppointmentDate;
--Q4. Vets who completed more than 10 appointments in the last 30 days (adjust the number to fit 
--your data), with their count.

SELECT V.VeterinarianID,CONCAT(FirstName,' ',LastName) AS Vetname,COUNT(AppointmentID) AS AppointmentTimes
FROM Appointment A JOIN Veterinarian V ON A.VeterinarianID=V.VeterinarianID
WHERE AppointmentStatus='Completed' AND AppointmentDate >=DATEADD(day,-30,CAST(GETDATE() AS date))
GROUP BY V.VeterinarianID,FirstName,LastName
HAVING COUNT(AppointmentID)>1 
-- Threshold changed from 10 to 1 because our sample data has fewer appointments per vet in the last 30 days.

-- Hand check for Q4: every completed appointment in the last 30 days, by vet
SELECT A.VeterinarianID, V.FirstName, V.LastName,
       A.AppointmentID, A.AppointmentDate, A.AppointmentStatus
FROM Appointment A
JOIN Veterinarian V ON A.VeterinarianID = V.VeterinarianID
WHERE A.AppointmentStatus = 'Completed'
  AND A.AppointmentDate >= DATEADD(day, -30, CAST(GETDATE() AS date))
ORDER BY A.VeterinarianID, A.AppointmentDate;

--Q5. Owners with more than one pet: name, number of pets, and the total amount they’ve been 
--billed.

--first step
SELECT COUNT(DISTINCT PetID) AS Petnum,ClientID
FROM PetOwner
GROUP BY ClientID
HAVING COUNT(DISTINCT PetID)>1
--second step
SELECT SUM(TotalAmount) AS bill,ClientID
FROM Invoice
GROUP BY ClientID
--third step
SELECT CASE WHEN C.ClientType='Shelter' THEN C.ShelterName
            ELSE CONCAT(C.FirstName,' ',C.LastName) END AS Ownername,   
PetCount.Petnum AS Numberofpets,
ISNULL(Billed.bill,0) AS TotalBilled
FROM Client C JOIN (SELECT COUNT(DISTINCT PetID) AS Petnum,ClientID FROM PetOwner GROUP BY ClientID
HAVING COUNT(DISTINCT PetID)>1) AS PetCount ON C.ClientID=PetCount.ClientID
LEFT JOIN (SELECT SUM(TotalAmount) AS bill,ClientID
FROM Invoice GROUP BY ClientID) AS Billed ON C.ClientID=Billed.ClientID
-- Pet count and billed total are calculated in separate subqueries
-- so that joining pets and invoices together does not double-count the bill.
-- Shelters have no first/last name, so ShelterName is shown instead.   

-- Hand check for Q5 (pets): every pet-owner link, by owner
SELECT PO.ClientID, C.FirstName, C.LastName, PO.PetID, P.PetName
FROM PetOwner PO
JOIN Client C ON PO.ClientID = C.ClientID
JOIN Pet P ON PO.PetID = P.PetID
ORDER BY PO.ClientID;

-- Hand check for Q5 (billing): every invoice billed to each client
SELECT I.ClientID, C.FirstName, C.LastName,
       I.InvoiceID, I.InvoiceDate, I.TotalAmount
FROM Invoice I
JOIN Client C ON I.ClientID = C.ClientID
ORDER BY I.ClientID, I.InvoiceDate;

--Q6. Dogs and cats with no vaccination in the last 12 months, with the date of their last vaccination (if
--any).

--subquery:
SELECT PetID,MAX(AppointmentDate) AS LastDate 
FROM Appointment A 
	JOIN AppointmentService ASP ON A.AppointmentID=ASP.AppointmentID
	JOIN Service S ON ASP.ServiceID=S.ServiceID
	WHERE AppointmentStatus='Completed' AND Category='Vaccine'
	GROUP BY PetID
-- Subquery finds each pet's most recent completed vaccination; LEFT JOIN keeps pets never vaccinated (NULL).
SELECT P.PetID,PetName,Species,LastAppointment.LastDate
FROM Pet P LEFT JOIN (
SELECT PetID,MAX(AppointmentDate) AS LastDate 
FROM Appointment A 
	JOIN AppointmentService ASP ON A.AppointmentID=ASP.AppointmentID
	JOIN Service S ON ASP.ServiceID=S.ServiceID
	WHERE AppointmentStatus='Completed' AND Category='Vaccine'
	GROUP BY PetID
	) AS LastAppointment 
	ON P.PetID=LastAppointment.PetID
WHERE (Species='Dog' OR Species='Cat' )
AND (LastAppointment.LastDate IS NULL OR LastAppointment.LastDate<DATEADD(month,-12,CAST(GETDATE() AS date)))

-- Hand check for Q6: every completed vaccination for dogs and cats
SELECT P.PetID, P.PetName, P.Species,
       A.AppointmentID, A.AppointmentDate, S.ServiceName
FROM Pet P
LEFT JOIN Appointment A ON P.PetID = A.PetID AND A.AppointmentStatus = 'Completed'
LEFT JOIN AppointmentService APS ON A.AppointmentID = APS.AppointmentID
LEFT JOIN Service S ON APS.ServiceID = S.ServiceID
WHERE P.Species IN ('Dog', 'Cat')
ORDER BY P.PetID, A.AppointmentDate;

--Q7. Invoices that still have a balance due: invoice, date, who it was billed to, total, amount paid, and 
--balance, largest balance first.

--subquery:
SELECT InvoiceID,ISNULL(SUM(PaymentAmount),0) AS Totalpayment
FROM Payment
GROUP BY InvoiceID
-- Payments are summed per invoice first so invoices with several payments are not repeated,
-- and ISNULL turns "no payments" into 0 so unpaid invoices are still included.
SELECT CASE WHEN ClientType='Shelter' THEN ShelterName
            ELSE CONCAT(FirstName,' ',LastName) END AS Clientname,   
I.InvoiceID,InvoiceDate,I.ClientID,TotalAmount,
ISNULL(totalpayment,0) AS Amountpaid,
TotalAmount-ISNULL(totalpayment,0) AS balance
FROM Invoice I 
LEFT JOIN (
SELECT InvoiceID,ISNULL(SUM(PaymentAmount),0) AS totalpayment
FROM Payment
GROUP BY InvoiceID
)
AS PaymentNum ON I.InvoiceID=PaymentNum.InvoiceID
JOIN Client ON I.ClientID=Client.ClientID
WHERE TotalAmount-ISNULL(totalpayment,0)>0
ORDER BY balance DESC
-- Shelters have no first/last name, so ShelterName is shown instead.   

-- Hand check for Q7: every invoice with each of its payments (unpaid invoices show NULL)
SELECT I.InvoiceID, I.TotalAmount,
       P.PaymentID, P.PaymentDate, P.PaymentAmount
FROM Invoice I
LEFT JOIN Payment P ON I.InvoiceID = P.InvoiceID
ORDER BY I.InvoiceID, P.PaymentDate;

--Q8. For each species: the number of pets and the number of completed appointments.
SELECT COUNT(DISTINCT P.PetID) AS Numpets,COUNT(AppointmentID) AS Numappointments,Species
FROM Pet P LEFT JOIN Appointment A ON A.PetID=P.PetID AND AppointmentStatus='Completed' 
GROUP BY Species
-- The Completed filter is in the ON clause, not WHERE, so pets with no completed
-- appointments are still counted in Numpets.

--Q9. For each clinic: the number of past appointments, how many were cancelled or no-shows, and 
--that as a percentage.

SELECT C.ClinicID,C.ClinicName,
COUNT(AppointmentID) AS PastAppointments,
SUM(CASE WHEN  AppointmentStatus='Cancelled'
OR AppointmentStatus='No-Show' THEN 1 ELSE 0 END) AS CancelledOrNoShow,
ROUND(SUM(CASE WHEN  AppointmentStatus='Cancelled' OR AppointmentStatus='No-Show' THEN 1 ELSE 0 END)*100.0/COUNT(AppointmentID),2) AS CancelRate
FROM Appointment A
JOIN Clinic C ON A.ClinicID=C.ClinicID
WHERE AppointmentDate<CAST(GETDATE() AS date )
GROUP BY C.ClinicID,ClinicName
-- Past = before today. Note: some appointments dated before today are still marked 'Scheduled' in the sample data; they are counted in PastAppointments.

-- Hand check for Q9: number of past appointments per clinic and status
-- Add up all rows for a clinic = PastAppointments
-- Cancelled + No-Show rows for a clinic = CancelledOrNoShow
-- CancelledOrNoShow x 100 / PastAppointments = CancelRate
SELECT ClinicID, AppointmentStatus, COUNT(*) AS NumAppointments
FROM Appointment
WHERE AppointmentDate < CAST(GETDATE() AS date)
GROUP BY ClinicID, AppointmentStatus
ORDER BY ClinicID, AppointmentStatus;

--Q10. Pets with more than one owner, listing each owner and who is the main contact.

--subquery:
SELECT PetID
FROM PetOwner
GROUP BY PetID
HAVING COUNT(ClientID)>1


SELECT P.PetID,PetName,PO.ClientID,IsPrimaryContact,CONCAT(FirstName,' ',LastName) AS Clientname,ShelterName
FROM Pet P JOIN PetOwner PO ON P.PetID=PO.PetID
JOIN Client C ON PO.ClientID=C.ClientID
WHERE P.PetID IN(
SELECT PetID FROM PetOwner
GROUP BY PetID
HAVING COUNT(ClientID)>1)
ORDER BY P.PetID, IsPrimaryContact DESC
-- Subquery finds pets with more than one owner; the outer query lists every owner of those pets.

-- Hand check for Q10: every pet-owner link, with the number of owners for each pet
-- Pets with NumOwners > 1 should appear in Q10, with one row per owner
SELECT PO.PetID, PO.ClientID, PO.IsPrimaryContact,
(SELECT COUNT(*) FROM PetOwner X WHERE X.PetID = PO.PetID) AS NumOwners
FROM PetOwner PO
ORDER BY PO.PetID, PO.IsPrimaryContact DESC;

--Q11. (UPDATE) Dr. Marsh is raising the current price of every vaccination by 5%. Make the 
--change, and explain in a comment why it doesn’t change any old invoices in your design.
SELECT *FROM Service WHERE Category='Vaccine'

UPDATE Service
SET CurrentPrice=1.05*CurrentPrice
WHERE Category='Vaccine'

SELECT *FROM Service WHERE Category='Vaccine'
-- The two prices are saved in different tables.
-- Service.CurrentPrice is the price I change this time.
-- AppointmentService.PriceCharged is the price charged when the vet completed the appointment and service; it was saved at that time.
-- Old invoice prices come from PriceCharged, not from CurrentPrice.
-- So this update only changes the Service table and does not change AppointmentService or Invoice.
-- Future vaccine services will be charged at the new price.

--Q12. (DELETE) Delete cancelled appointments that are more than 2 years old and have nothing 
--attached to them (no invoice, services or prescriptions).
-- Preview the rows that will be deleted
SELECT*FROM Appointment 
WHERE AppointmentDate<CAST(DATEADD(year,-2,GETDATE()) AS date) 
AND AppointmentStatus='Cancelled' 
AND AppointmentID NOT IN (SELECT AppointmentID FROM Prescription)
AND AppointmentID NOT IN (SELECT AppointmentID FROM Invoice)
AND AppointmentID NOT IN (SELECT AppointmentID FROM AppointmentService)
-- Delete them
Delete FROM Appointment 
WHERE AppointmentDate<CAST(DATEADD(year,-2,GETDATE()) AS date) 
AND AppointmentStatus='Cancelled' 
AND AppointmentID NOT IN (SELECT AppointmentID FROM Prescription)
AND AppointmentID NOT IN (SELECT AppointmentID FROM Invoice)
AND AppointmentID NOT IN (SELECT AppointmentID FROM AppointmentService)