/*

This project demonstrates a comprehensive workflow for cleaning and transforming real-world housing data in SQL Server. 
Using the NashvilleHousing dataset, key data quality challenges are systematically addressed, including:

	Standardizing inconsistent data formats and types

	Filling in missing values by leveraging cross-row relationships

	Normalizing and splitting compound address fields for improved analysis

	Mapping categorical variables to clear labels

	Removing duplicate records based on composite keys using window functions

	Dropping irrelevant columns to refine the data model

Each step follows data cleaning best practices for reliability, readability, and auditability in downstream analytics. 
The approach balances efficiency with transparent logic, supporting both robust reporting and direct database management tasks.

*/

USE data_cleaning_project1;

-- Quick overview of the raw data.
Select *
From NashvilleHousing;

--------------------------------------------------------------------------------------------------------------------------

-- Standardize Date Format

ALTER TABLE NashvilleHousing
ALTER COLUMN SaleDate DATE;

SELECT SaleDate
FROM NashvilleHousing;

 --------------------------------------------------------------------------------------------------------------------------

-- Populate Property Address data

-- Select all records from the NashvilleHousing table ordered by ParcelID for overview of data
SELECT *
FROM NashvilleHousing
ORDER BY ParcelID


-- Find records with NULL PropertyAddress and try to find corresponding records with the same ParcelID but different UniqueID that have a non-NULL PropertyAddress.
-- The ISNULL function returns the PropertyAddress from 'a' if not NULL, otherwise from 'b'.
SELECT a.ParcelID, a.PropertyAddress, b.ParcelID, b.PropertyAddress, ISNULL(a.PropertyAddress,b.PropertyAddress)
FROM NashvilleHousing a
JOIN NashvilleHousing b
	ON a.ParcelID = b.ParcelID
	AND a.[UniqueID] <> b.[UniqueID]
WHERE a.PropertyAddress IS NULL;


-- Update records with NULL PropertyAddress by setting that field to the non-NULL PropertyAddress from another record with the same ParcelID but different UniqueID.
-- This fills in missing addresses based on existing duplicates in the table.
Update a
SET PropertyAddress = ISNULL(a.PropertyAddress,b.PropertyAddress)
FROM NashvilleHousing a
JOIN NashvilleHousing b
	ON a.ParcelID = b.ParcelID
	AND a.[UniqueID] <> b.[UniqueID]
WHERE a.PropertyAddress IS NULL;

--------------------------------------------------------------------------------------------------------------------------

-- Breaking out Address into Individual Columns (Address, City, State)


--Split PropertyAddress into street address and city based on first comma to improve data accuracy in reporting.
SELECT
SUBSTRING(PropertyAddress, 1, CHARINDEX(',', PropertyAddress) -1)
, SUBSTRING(PropertyAddress, CHARINDEX(',', PropertyAddress) + 1 , LEN(PropertyAddress))
FROM NashvilleHousing;

-- Add new column PropertySplitAddress to store separated street address part (NVARCHAR 255)
ALTER TABLE NashvilleHousing
ALTER TABLE NashvilleHousing
ADD PropertySplitAddress NVARCHAR(255);

-- Populate PropertySplitAddress with substring before first comma from PropertyAddress
Update NashvilleHousing
SET PropertySplitAddress = SUBSTRING(PropertyAddress, 1, CHARINDEX(',', PropertyAddress) -1);

-- Add new column PropertySplitCity to store city extracted from address
ALTER TABLE NashvilleHousing
ADD PropertySplitCity NVARCHAR(255);

-- Populate PropertySplitCity with substring after first comma from PropertyAddress
Update NashvilleHousing
SET PropertySplitCity = SUBSTRING(PropertyAddress, CHARINDEX(',', PropertyAddress) + 1 , LEN(PropertyAddress));

-- Retrieve all records including newly added address columns for verification and further use
SELECT *
FROM NashvilleHousing;


-- Retrieve OwnerAddress values for inspection before splitting
SELECT OwnerAddress
FROM NashvilleHousing;


--Use PARSENAME to split OwnerAddress by replacing commas with dots, extracting parts starting from the right:
	--Part 3: likely the street address
	--Part 2: city
	--Part 1: state
SELECT
PARSENAME(REPLACE(OwnerAddress, ',', '.') , 3)
,PARSENAME(REPLACE(OwnerAddress, ',', '.') , 2)
,PARSENAME(REPLACE(OwnerAddress, ',', '.') , 1)
FROM NashvilleHousing;


-- Add new columnss OwnerSplitAddress to store parsed address parts
ALTER TABLE NashvilleHousing
Add OwnerSplitAddress Nvarchar(255);

ALTER TABLE NashvilleHousing
Add OwnerSplitCity Nvarchar(255);

ALTER TABLE NashvilleHousing
Add OwnerSplitState Nvarchar(255);


-- Populate columns using PARSENAME for structured parsing
Update NashvilleHousing
SET OwnerSplitAddress = PARSENAME(REPLACE(OwnerAddress, ',', '.') , 3)

Update NashvilleHousing
SET OwnerSplitCity = PARSENAME(REPLACE(OwnerAddress, ',', '.') , 2)

Update NashvilleHousing
SET OwnerSplitState = PARSENAME(REPLACE(OwnerAddress, ',', '.') , 1)

-- Final check of table data with all address components split and stored in dedicated columns
Select *
From NashvilleHousing;

--------------------------------------------------------------------------------------------------------------------------

-- Change Y and N to Yes and No in "Sold as Vacant" field


-- Count and display the number of records for each distinct value in SoldAsVacant, showing distribution of this flag
SELECT DISTINCT(SoldAsVacant), COUNT(SoldAsVacant)
FROM NashvilleHousing
GROUP BY SoldAsVacant
ORDER BY 2;	

-- Map abbreviated SoldAsVacant values ('Y', 'N') to full text labels ('Yes', 'No') for clearer readability in result set
SELECT SoldAsVacant
, CASE WHEN SoldAsVacant = 'Y' THEN 'Yes'
	   WHEN SoldAsVacant = 'N' THEN 'No'
	   ELSE SoldAsVacant
	   END
FROM NashvilleHousing;

-- Update the SoldAsVacant column values from abbreviations to full descriptive terms to standardize data in table.
UPDATE NashvilleHousing
SET SoldAsVacant = CASE WHEN SoldAsVacant = 'Y' THEN 'Yes'
	   WHEN SoldAsVacant = 'N' THEN 'No'
	   ELSE SoldAsVacant
	   END;

-----------------------------------------------------------------------------------------------------------------------------------------------------------

-- Remove Duplicates

-- Identify duplicate records based on key attributes using a window function
WITH RowNumCTE AS(
SELECT *,
	ROW_NUMBER() OVER (
	PARTITION BY ParcelID,
				 PropertyAddress,
				 SalePrice,
				 SaleDate,
				 LegalReference
				 ORDER BY
					UniqueID
					) row_num
FROM NashvilleHousing
)
SELECT *
FROM RowNumCTE
WHERE row_num > 1
ORDER BY PropertyAddress;

-- Remove redundant duplicate records while keeping the first occurrence for each group
WITH RowNumCTE AS(
SELECT *,
	ROW_NUMBER() OVER (
	PARTITION BY ParcelID,
				 PropertyAddress,
				 SalePrice,
				 SaleDate,
				 LegalReference
				 ORDER BY
					UniqueID
					) row_num
FROM NashvilleHousing
)
DELETE
FROM RowNumCTE
WHERE row_num > 1;

-- Verify data cleanup by displaying the current state of the table
SELECT *
FROM NashvilleHousing;

---------------------------------------------------------------------------------------------------------

-- Delete Unused Columns

ALTER TABLE NashvilleHousing
DROP COLUMN OwnerAddress, TaxDistrict, PropertyAddress;
















