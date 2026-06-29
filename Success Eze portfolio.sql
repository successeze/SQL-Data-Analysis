-- Q1: Who are our top 5 customers based on their total lifetime spending?
SELECT 
    c.CustomerID,
    p.FirstName,
    p.LastName,
    SUM(soh.TotalDue) AS TotalLifetimeSpend
FROM sales_customer c
INNER JOIN sales_salesorderheader soh ON c.CustomerID = soh.CustomerID
INNER JOIN person_person p ON c.PersonID = p.BusinessEntityID
GROUP BY c.CustomerID, p.FirstName, p.LastName
ORDER BY TotalLifetimeSpend DESC
LIMIT 5;

-- Q2: What is the total revenue and total discount given out for each product category?
SELECT 
    pc.Name AS ProductCategory,
    SUM(sod.OrderQty * sod.UnitPrice) AS GrossRevenue,
    SUM(sod.OrderQty * sod.UnitPrice * sod.UnitPriceDiscount) AS TotalDiscountsGiven
FROM Production_ProductCategory pc
INNER JOIN Production_ProductSubcategory psc ON pc.ProductCategoryID = psc.ProductCategoryID
INNER JOIN Production_Product prod ON psc.ProductSubcategoryID = prod.ProductSubcategoryID
INNER JOIN Sales_SalesOrderDetail sod ON prod.ProductID = sod.ProductID
GROUP BY pc.Name
ORDER BY GrossRevenue DESC;


-- Q3: Forecast future sales trends using historical monthly sales performance.
SELECT
    YEAR(soh.OrderDate) AS SalesYear,
    MONTH(soh.OrderDate) AS SalesMonth,
    COUNT(DISTINCT soh.SalesOrderID) AS TotalOrders,
    SUM(sod.LineTotal) AS MonthlyRevenue
FROM Sales_SalesOrderHeader soh
INNER JOIN Sales_SalesOrderDetail sod
    ON soh.SalesOrderID = sod.SalesOrderID
GROUP BY
    YEAR(soh.OrderDate),
    MONTH(soh.OrderDate)
ORDER BY
    SalesYear,
    SalesMonth;

-- Q4: What are the monthly sales trend patterns across different calendar years?
SELECT 
    YEAR(soh.OrderDate) AS OrderYear,
    MONTH(soh.OrderDate) AS OrderMonth,
    COUNT(DISTINCT soh.SalesOrderID) AS UniqueOrders,
    SUM(sod.LineTotal) AS TotalCalculatedRevenue
FROM Sales_SalesOrderHeader soh
INNER JOIN Sales_SalesOrderDetail sod ON soh.SalesOrderID = sod.SalesOrderID
GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate)
ORDER BY OrderYear DESC, OrderMonth ASC;

-- Q5: Which 10 cities have the highest volume of online customer orders shipped to them?
SELECT 
    a.City,
    sp.Name AS StateProvince,
    cr.Name AS CountryRegion,
    COUNT(soh.SalesOrderID) AS ShipsToCityCount
FROM Person_Address a
INNER JOIN Person_StateProvince sp ON a.StateProvinceID = sp.StateProvinceID
INNER JOIN Person_CountryRegion cr ON sp.CountryRegionCode = cr.CountryRegionCode
INNER JOIN Sales_SalesOrderHeader soh ON a.AddressID = soh.ShipToAddressID
GROUP BY a.City, sp.Name, cr.Name
ORDER BY ShipsToCityCount DESC
LIMIT 10;

-- Q6: Which sales representatives generated the highest revenue from customer orders?
SELECT
    p.FirstName,
    p.LastName,
    COUNT(soh.SalesOrderID) AS TotalOrders,
    SUM(soh.TotalDue) AS TotalRevenueGenerated
FROM Sales_SalesPerson sp
INNER JOIN Person_Person p
    ON sp.BusinessEntityID = p.BusinessEntityID
INNER JOIN Sales_SalesOrderHeader soh
    ON sp.BusinessEntityID = soh.SalesPersonID
GROUP BY p.FirstName, p.LastName
ORDER BY TotalRevenueGenerated DESC;

-- Q7: What are the preferred shipping methods used by our different business channels?
SELECT 
    sm.Name AS ShippingMethodName,
    COUNT(soh.SalesOrderID) AS ShipmentCount,
    AVG(DATEDIFF(soh.ShipDate, soh.OrderDate)) AS AvgDaysToShip
FROM Purchasing_ShipMethod sm
INNER JOIN Sales_SalesOrderHeader soh ON sm.ShipMethodID = soh.ShipMethodID
GROUP BY sm.Name
ORDER BY ShipmentCount DESC;

-- Q8: Break down total sales amounts based on the credit card types used for payments.
SELECT 
    cc.CardType,
    COUNT(soh.SalesOrderID) AS TransactionCount,
    SUM(soh.TotalDue) AS TotalChargedAmount
FROM Sales_CreditCard cc
INNER JOIN Sales_SalesOrderHeader soh ON cc.CreditCardID = soh.CreditCardID
GROUP BY cc.CardType
ORDER BY TotalChargedAmount DESC;

-- Q9: Which products are running critically low in inventory warehouses compared to their safety stock level?
SELECT 
    p.ProductID,
    p.Name AS ProductName,
    p.SafetyStockLevel,
    SUM(pi.Quantity) AS CurrentInStockQuantity
FROM Production_Product p
INNER JOIN Production_ProductInventory pi ON p.ProductID = pi.ProductID
GROUP BY p.ProductID, p.Name, p.SafetyStockLevel
HAVING SUM(pi.Quantity) < p.SafetyStockLevel
ORDER BY CurrentInStockQuantity ASC;


-- Q10: Who are our vendors, what do they supply, and what are their average shipping lead times?
SELECT 
    v.Name AS VendorName,
    p.Name AS SuppliedProductName,
    pv.AverageLeadTime,
    pv.StandardPrice
FROM Purchasing_Vendor v
INNER JOIN Purchasing_ProductVendor pv ON v.BusinessEntityID = pv.BusinessEntityID
INNER JOIN Production_Product p ON pv.ProductID = p.ProductID
WHERE v.ActiveFlag = 1
ORDER BY v.Name, pv.AverageLeadTime DESC;

-- Q11: Find products that have been ordered via purchase orders but have high rejection rates from vendors.
SELECT 
    p.Name AS ProductName,
    SUM(pod.OrderQty) AS TotalUnitsOrdered,
    SUM(pod.RejectedQty) AS TotalUnitsRejected,
    (SUM(pod.RejectedQty) * 100.0) / SUM(pod.OrderQty) AS RejectionPercentage
FROM Production_Product p
INNER JOIN Purchasing_PurchaseOrderDetail pod ON p.ProductID = pod.ProductID
GROUP BY p.Name
HAVING SUM(pod.RejectedQty) > 0
ORDER BY RejectionPercentage DESC;

-- Q12: Find specific products whose retail price is higher than the average price of their subcategory.
SELECT 
    p.Name AS ProductName,
    p.ListPrice,
    ps.Name AS SubcategoryName
FROM Production_Product p
INNER JOIN Production_ProductSubcategory ps ON p.ProductSubcategoryID = ps.ProductSubcategoryID
WHERE p.ListPrice > (
    SELECT AVG(sub_p.ListPrice) 
    FROM Production_Product sub_p 
    WHERE sub_p.ProductSubcategoryID = p.ProductSubcategoryID
)
ORDER BY ps.Name, p.ListPrice DESC;

-- Q13: Identify high-value enterprise orders that contained an individual item sale worth more than $1,500.
SELECT 
    soh.SalesOrderID,
    soh.OrderDate,
    CONCAT(p.FirstName, ' ', p.LastName) AS SalesPersonName,
    soh.TotalDue
FROM Sales_SalesOrderHeader soh
INNER JOIN Sales_SalesPerson sp ON soh.SalesPersonID = sp.BusinessEntityID
INNER JOIN Person_Person p ON sp.BusinessEntityID = p.BusinessEntityID
WHERE soh.SalesOrderID IN (
    SELECT SalesOrderID 
    FROM Sales_SalesOrderDetail 
 WHERE (OrderQty * UnitPrice) > 1500
);

-- Q14: Extract a list of VIP corporate clients who have spent more money than our average customer spending.
SELECT 
    c.CustomerID,
    p.FirstName,
    p.LastName,
    SUM(soh.TotalDue) AS ClientTotalSpent
FROM Sales_Customer c
INNER JOIN Sales_SalesOrderHeader soh ON c.CustomerID = soh.CustomerID
INNER JOIN Person_Person p ON c.PersonID = p.BusinessEntityID
GROUP BY c.CustomerID, p.FirstName, p.LastName
HAVING SUM(soh.TotalDue) > (
    -- Subquery to calculate global average customer lifetime spending
    SELECT AVG(CustomerTotals.LifetimeSpend)
    FROM (
        SELECT SUM(TotalDue) AS LifetimeSpend
        FROM Sales_SalesOrderHeader
        GROUP BY CustomerID
    ) AS CustomerTotals
)
ORDER BY ClientTotalSpent DESC;


-- Q15: Which employees have active sales quotas and have exceeded their year-to-date sales targets?
SELECT 
    p.FirstName,
    p.LastName,
    e.JobTitle,
    sp.SalesQuota,
    sp.SalesYTD,
    (sp.SalesYTD - sp.SalesQuota) AS AmountExceededBy
FROM HumanResources_Employee e
INNER JOIN Person_Person p ON e.BusinessEntityID = p.BusinessEntityID
INNER JOIN Sales_SalesPerson sp ON e.BusinessEntityID = sp.BusinessEntityID
WHERE sp.SalesQuota IS NOT NULL AND sp.SalesYTD > sp.SalesQuota
ORDER BY AmountExceededBy DESC;