/* global ethers */
/* eslint prefer-const: "off" */

const { getSelectors, FacetCutAction } = require('./libraries/diamond.js')

async function deployDiamond () {
  const accounts = await ethers.getSigners()
  const contractOwner = accounts[0]

  // deploy DiamondCutFacet
  const DiamondCutFacet = await ethers.getContractFactory('DiamondCutFacet')
  const diamondCutFacet = await DiamondCutFacet.deploy()
  await diamondCutFacet.deployed()
  console.log('DiamondCutFacet deployed:', diamondCutFacet.address)

  // deploy DiamondInit
  // DiamondInit provides a function that is called when the diamond is upgraded to initialize state variables
  // Read about how the diamondCut function works here: https://eips.ethereum.org/EIPS/eip-2535#addingreplacingremoving-functions
  const DiamondInit = await ethers.getContractFactory('DiamondInit')
  const diamondInit = await DiamondInit.deploy()
  await diamondInit.deployed()
  console.log('DiamondInit deployed:', diamondInit.address)

  // deploy facets
  console.log('')
  console.log('Deploying facets')
  const FacetNames = [
    'DiamondLoupeFacet',
    'OwnershipFacet',
    'ERC20Facet',
    'ERC20MetaUriFacet'  // Added ERC20MetaUriFacet
  ]
  const cut = []
  for (const FacetName of FacetNames) {
    const Facet = await ethers.getContractFactory(FacetName)
    const facet = await Facet.deploy()
    await facet.deployed()
    console.log(`${FacetName} deployed: ${facet.address}`)
    cut.push({
      facetAddress: facet.address,
      action: FacetCutAction.Add,
      functionSelectors: getSelectors(facet)
    })
  }

  // deploy Diamond and Mint using delegatecall in the Diamond.sol constructor
  const Diamond = await ethers.getContractFactory('Diamond')
  const diamond = await Diamond.deploy(
    contractOwner.address, 
    diamondCutFacet.address, 
    "Orsini Bin Laden", 
    "OBL", 
    18, 
    1000000, 
    cut[2].facetAddress, // ERC20Facet address
    "0x40c10f19000000000000000000000000617cd3db0cbf26f323d5b72975c5311343e0911500000000000000000000000000000000000000000000000000000000000f4240"
  )
  await diamond.deployed()
  console.log('Diamond deployed:', diamond.address)

  // upgrade diamond with facets
  console.log('')
  console.log('Diamond Cut:', cut)
  const diamondCut = await ethers.getContractAt('IDiamondCut', diamond.address)
  let tx
  let receipt
  // call to init function
  let functionCall = diamondInit.interface.encodeFunctionData('init')
  tx = await diamondCut.diamondCut(cut, diamondInit.address, functionCall)
  console.log('Diamond cut tx: ', tx.hash)
  receipt = await tx.wait()
  if (!receipt.status) {
    throw Error(`Diamond upgrade failed: ${tx.hash}`)
  }
  console.log('Completed diamond cut')

  // Test ERC20 functionality
  console.log('')
  console.log('Testing ERC20 Token...')
  const token = await ethers.getContractAt("ERC20Facet", diamond.address)
  const name = await token.name()
  const symbol = await token.symbol()
  const decimals = await token.decimals()
  const totalSupply = await token.totalSupply()
  const balance = await token.balanceOf(contractOwner.address)

  console.log('Token Name:', name)
  console.log('Token Symbol:', symbol)
  console.log('Decimals:', decimals)
  console.log('Total Supply:', Number(totalSupply))
  console.log('Owner Balance:', Number(balance))

  // Test ERC20MetaUriFacet
  console.log('')
  console.log('Testing Token Metadata...')
  const metaUri = await ethers.getContractAt("ERC20MetaUriFacet", diamond.address)
  const tokenURI = await metaUri.tokenURI()
  console.log('Token URI (first 100 chars):', tokenURI.substring(0, 100) + '...')
  console.log('Full Token URI available - contains OBL logo and metadata')

  // Optional: Decode and display the metadata
  try {
    const base64Data = tokenURI.split(',')[1]
    const decodedData = Buffer.from(base64Data, 'base64').toString('utf-8')
    const metadata = JSON.parse(decodedData)
    console.log('')
    console.log('Decoded Metadata:')
    console.log(JSON.stringify(metadata, null, 2))
  } catch (e) {
    console.log('Note: Run this in Node.js environment to see decoded metadata')
  }

  return diamond.address
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
if (require.main === module) {
  deployDiamond()
    .then(() => process.exit(0))
    .catch(error => {
      console.error(error)
      process.exit(1)
    })
}

exports.deployDiamond = deployDiamond