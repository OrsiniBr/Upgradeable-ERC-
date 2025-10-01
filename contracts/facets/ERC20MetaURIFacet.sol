// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "../libraries/LibERC20Storage.sol";

contract ERC20MetaUriFacet {
    ERC20Storage internal token;

    /**
     * @dev Returns the token URI with ERC721-style metadata
     * This includes token name, symbol, decimals, total supply, and logo image
     * @return A base64-encoded JSON metadata string
     */
    function tokenURI() public view returns (string memory) {
        // Get token details
        string memory tokenName = token._name;
        string memory tokenSymbol = token._symbol;
        uint8 tokenDecimals = token._decimal;
        uint256 tokenTotalSupply = token._totalSupply;

        // Create the metadata JSON
        string memory json = string(
            abi.encodePacked(
                '{"name":"',
                tokenName,
                '","symbol":"',
                tokenSymbol,
                '","decimals":',
                _uint2str(tokenDecimals),
                ',"totalSupply":"',
                _uint2str(tokenTotalSupply),
                '","description":"',
                tokenName,
                ' (',
                tokenSymbol,
                ') - ERC20 Token","image":"',
                _getTokenImage(),
                '","attributes":[',
                '{"trait_type":"Type","value":"ERC20 Token"},',
                '{"trait_type":"Decimals","value":"',
                _uint2str(tokenDecimals),
                '"},',
                '{"trait_type":"Total Supply","value":"',
                _uint2str(tokenTotalSupply),
                '"}',
                ']}'
            )
        );

        // Encode to base64
        return string(
            abi.encodePacked(
                "data:application/json;base64,",
                _base64Encode(bytes(json))
            )
        );
    }

    /**
     * @dev Returns the token logo image as a base64-encoded SVG
     * Custom OBL token logo
     */
    function _getTokenImage() internal pure returns (string memory) {
        // OBL Logo SVG
        string memory svg = string(
            abi.encodePacked(
                '<svg width="200" height="200" viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg">',
                '<circle cx="100" cy="100" r="90" fill="#3B82F6" opacity="0.1"/>',
                '<circle cx="70" cy="100" r="25" fill="none" stroke="#3B82F6" stroke-width="8"/>',
                '<path d="M 100 75 L 100 125" stroke="#10B981" stroke-width="8" stroke-linecap="round"/>',
                '<path d="M 100 75 Q 125 75 125 100 Q 125 125 100 125" fill="none" stroke="#10B981" stroke-width="8"/>',
                '<path d="M 150 75 L 150 125 L 175 125" fill="none" stroke="#EF4444" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>',
                '<circle cx="70" cy="100" r="8" fill="#3B82F6" opacity="0.6"/>',
                '<circle cx="125" cy="100" r="8" fill="#10B981" opacity="0.6"/>',
                '<circle cx="162" cy="100" r="8" fill="#EF4444" opacity="0.6"/>',
                '</svg>'
            )
        );

        return string(
            abi.encodePacked(
                "data:image/svg+xml;base64,",
                _base64Encode(bytes(svg))
            )
        );
    }

    /**
     * @dev Converts uint256 to string
     */
    function _uint2str(uint256 _i) internal pure returns (string memory) {
        if (_i == 0) {
            return "0";
        }
        uint256 j = _i;
        uint256 len;
        while (j != 0) {
            len++;
            j /= 10;
        }
        bytes memory bstr = new bytes(len);
        uint256 k = len;
        while (_i != 0) {
            k = k - 1;
            uint8 temp = (48 + uint8(_i - (_i / 10) * 10));
            bytes1 b1 = bytes1(temp);
            bstr[k] = b1;
            _i /= 10;
        }
        return string(bstr);
    }

    /**
     * @dev Base64 encoding
     */
    function _base64Encode(bytes memory data) internal pure returns (string memory) {
        if (data.length == 0) return "";

        string memory table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        uint256 encodedLen = 4 * ((data.length + 2) / 3);
        string memory result = new string(encodedLen + 32);

        assembly {
            let tablePtr := add(table, 1)
            let resultPtr := add(result, 32)
            let dataPtr := data
            let endPtr := add(dataPtr, mload(data))
            let count := 0

            for {} lt(dataPtr, endPtr) {} {
                dataPtr := add(dataPtr, 3)
                let input := mload(dataPtr)

                mstore8(resultPtr, mload(add(tablePtr, and(shr(18, input), 0x3F))))
                resultPtr := add(resultPtr, 1)
                mstore8(resultPtr, mload(add(tablePtr, and(shr(12, input), 0x3F))))
                resultPtr := add(resultPtr, 1)
                mstore8(resultPtr, mload(add(tablePtr, and(shr(6, input), 0x3F))))
                resultPtr := add(resultPtr, 1)
                mstore8(resultPtr, mload(add(tablePtr, and(input, 0x3F))))
                resultPtr := add(resultPtr, 1)
            }

            switch mod(mload(data), 3)
            case 1 {
                mstore(sub(resultPtr, 2), shl(240, 0x3d3d))
            }
            case 2 {
                mstore(sub(resultPtr, 1), shl(248, 0x3d))
            }

            mstore(result, encodedLen)
        }

        return result;
    }
}